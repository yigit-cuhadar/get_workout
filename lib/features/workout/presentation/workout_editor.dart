import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/grouping.dart' as grouping;
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_queries.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../programs/domain/program.dart';
import '../../settings/domain/retyped_weights.dart';
import '../../settings/domain/user_settings.dart';
import '../domain/effort.dart';
import '../domain/progression_card.dart';
import '../domain/exercise_stats.dart';
import '../domain/set_logging.dart';
import '../domain/set_selection.dart';
import '../domain/workout.dart';
import '../domain/warmups.dart';
import '../domain/workout_editing.dart' as editing;

/// What the exercise cards and the set bar show of a workout being edited.
abstract interface class EditedWorkout {
  Workout? get workout;

  /// The open exercise and selected set as last picked or moved by an edit;
  /// null follows the next set to do. See [EditedSelection.selection].
  SetSelection? get picked;

  /// The exercises whose effort is asked, answered or not: those last
  /// finished (see [effortAsked]), until the next ones are.
  List<int> get asking;

  /// Whether the set bar shows the question of [asking] in place of the
  /// selected set: from the tick that finished them until all are answered,
  /// a set is picked or ticked, or an edit moves sets.
  bool get panelAsks;

  /// Whether the tick that made [panelAsks] true started a rest, so the
  /// question shows the rest under it and stays when the page is left.
  bool get askingWithRest;

  /// The stats of the workout's exercises that have arrived.
  Map<String, ExerciseStats?> get stats;

  /// A set that could not be ticked for missing or wrong values.
  SetRef? get invalidSet;

  /// What the set did last time; see [lastTimeSet].
  WorkoutSet? lastTime(SetRef ref);

  /// The values an empty field of the set shows, and takes when ticked.
  SetValues suggestion(SetRef ref);
}

extension EditedSelection on EditedWorkout {
  /// What is open and selected now; see [resolveSelection].
  SetSelection? get selection => resolveSelection(workout, picked);

  /// The set the effort question of [exercise] is about, null while none is
  /// asked; see [questionSet].
  SetRef? askedSet(int exercise) => questionSet(workout, asking, exercise);

  /// The set the set bar asks the effort of instead of showing the selected
  /// set: while [panelAsks], the first of [asking] not answered yet.
  SetRef? get questionRef => panelAsks ? unratedSet(workout, asking) : null;

  /// The set whose effort row shows under the selected set's values; see
  /// [effortRowSet].
  SetRef? get effortRowRef => effortRowSet(workout, selection);
}

/// What only the workout in progress offers beside editing: the rest
/// after each exercise, which the user can change there, and today's
/// progression targets.
abstract interface class RunningWorkout {
  /// The rest in seconds after a set of exercise [index], or after each
  /// round of its group; see `groupRestS`.
  int exerciseRestS(int index);

  /// [exerciseRestS], or null while rests are off or it is none.
  int? roundRestS(int index);

  /// Sets [exerciseRestS] of exercise [index] (its group's) for this
  /// workout, from the next rest on.
  void setExerciseRest(int index, int seconds);

  /// What the card of exercise [index] shows about today's target, null for
  /// none.
  ProgressionCard? progressionCard(int index);

  /// Fills the working sets of exercise [index] not done yet with its
  /// target and closes the card.
  void useProgression(int index);

  /// Closes the card of exercise [index] for this workout (Not today).
  void hideProgression(int index);

  /// Takes back the targets auto-fill put into exercise [index].
  void undoProgression(int index);

  /// Closes the free user's locked card for every exercise of this workout.
  void dismissProgressionLock();

  /// Saves [kg] as the weight step of exercise [index]'s progression, or
  /// with null goes back to the automatic one. False when it could not be
  /// saved; the step in use stays what the account holds.
  Future<bool> pickProgressionStep(int index, double? kg);
}

/// Editing a workout's exercises and sets, shared by the workout in
/// progress and the editing of a stored one. Each change goes through
/// [edit], which decides whether the workout can be changed now. The
/// selection follows every change: see `set_selection.dart`.
mixin WorkoutEditor<S extends EditedWorkout> on Cubit<S> {
  /// Applies [change] to the workout, when it can be edited now, with the
  /// selection [select] gives for the changed workout (unchanged without
  /// it). [movesSets] tells that sets may have moved or gone, so a
  /// reference to one held elsewhere may no longer point at it, and
  /// [movedTo] where the exercises went when any did.
  void edit(
    Workout Function(Workout workout) change, {
    bool movesSets = false,
    MovedTo? movedTo,
    SetSelection? Function(Workout after)? select,
  });

  /// Whether [edit] changes the workout now.
  bool get canEdit;

  /// Emits the state with [picked] as the selection; any pick ends
  /// [EditedWorkout.panelAsks].
  void emitPicked(SetSelection? picked);

  /// Notes that warm-ups were added to the workout automatically.
  void noteWarmupsAdded();

  /// Ticks the set done, or unticks it.
  void toggleDone(SetRef ref);

  /// The live exercises by id, for alternatives.
  Map<String, Exercise> get knownExercises;

  /// The warm-ups exercises added or swapped in start with (see
  /// [warmedUp]); null for none.
  WarmupSettings? get warmupSettings;

  /// Keyed by set and drop (null for the set's own weight).
  final _retyped = RetypedWeights<(SetRef, int?)>();

  void selectSet(SetRef ref) {
    if (hasSet(ref)) emitPicked(ref);
  }

  /// Opens exercise [index]: see [openedExercise].
  void openExercise(int index) {
    final workout = state.workout;
    if (workout != null && _has(workout.exercises, index)) {
      emitPicked(openedExercise(workout, index));
    }
  }

  void setNote(String text) =>
      edit((workout) => workout.copyWith(note: () => _note(text)));

  /// Adds [exercises], named in [language], as many as fit; false when none
  /// was added.
  bool addExercises(List<Exercise> exercises, String language) {
    final before = state.workout;
    final current = state.selection;
    final room = WorkoutLimits.maxExercises - (before?.exercises.length ?? 0);
    final fresh = [
      for (final exercise in exercises.take(room < 0 ? 0 : room))
        editing.exerciseFor(exercise, language),
    ];
    final settings = warmupSettings;
    final added = settings == null
        ? fresh
        : warmedUpAll(fresh, before?.exercises ?? const [], settings);
    _editExercises(
      (list) => [...list, ...added],
      select: (after) => before == null
          ? null
          : selectionAfterExercisesAdded(before, after, current),
    );
    final changed = state.workout?.exercises.length != before?.exercises.length;
    if (changed && added.any((e) => e.sets.any((set) => set.isWarmup))) {
      noteWarmupsAdded();
    }
    return changed;
  }

  void removeExercise(int index) {
    final current = state.selection;
    _editExercises(
      (list) => _has(list, index) ? grouping.removeItem(list, index) : list,
      movesSets: true,
      movedTo: (i) => exerciseAfterRemoval(i, index),
      select: (_) => selectionAfterExerciseRemoved(current, index),
    );
  }

  /// Its untouched warm-ups go when the new exercise may have none there
  /// (see [warmupsAllowed], [withoutUnusedWarmups]); one without a done set gets warm-ups as one
  /// added would. When that changes its sets, it opens on its first undone.
  /// With a done set the done sets stay on it and the others move to
  /// [exercise] right after it (see `swapKeepingLogged`), which opens on
  /// its first set. False, with nothing changed, when the workout is too
  /// full for that second exercise.
  bool swapExercise(int index, Exercise exercise, String language) {
    final before = state.workout?.exercises.elementAtOrNull(index);
    if (before == null || !canEdit) return true;
    if (before.doneSets.isNotEmpty) {
      if (state.workout!.exercises.length >= WorkoutLimits.maxExercises) {
        return false;
      }
      final split = editing.swapKeepingLogged(
        state.workout!.exercises,
        index,
        exercise,
        language,
      );
      final settings = warmupSettings;
      final earlier = split.exercises.take(split.swapped).toList();
      final moved = split.exercises[split.swapped];
      final fitted = withoutUnusedWarmups(
        moved,
        moved,
        allowed: warmupsAllowed(moved, earlier, settings),
      );
      final kept = fitted.sets.isEmpty
          ? fitted.copyWith(sets: const [WorkoutSet()])
          : fitted;
      _editExercises(
        (_) => [
          for (final (i, e) in split.exercises.indexed)
            i == split.swapped ? kept : e,
        ],
        movesSets: true,
        movedTo: split.movedTo,
        select: (after) => openedExercise(after, split.swapped),
      );
      return true;
    }
    final swapped = editing.swapExercise(before, exercise, language);
    final settings = warmupSettings;
    final earlier = state.workout!.exercises.take(index).toList();
    final kept = withoutUnusedWarmups(
      before,
      swapped,
      allowed: warmupsAllowed(swapped, earlier, settings),
    );
    final fitted = before.doneSets.isEmpty && settings != null
        ? warmedUp(kept, earlier, settings)
        : kept;
    final resized = fitted.sets.length != swapped.sets.length;
    final current = state.selection;
    _retyped.clear();
    _editExercise(
      index,
      (_) => fitted,
      movesSets: resized,
      select: (after) => resized && current?.exercise == index
          ? openedExercise(after, index)
          : current,
    );
    if (fitted.sets.length > kept.sets.length) noteWarmupsAdded();
    return true;
  }

  /// [to] is where the exercise lands; see [grouping.moveItem].
  void moveExercise(int from, int to) {
    final before = state.workout?.exercises;
    final current = state.selection;
    if (before == null || !_has(before, from) || !_has(before, to)) return;
    _editExercises(
      (list) => grouping.moveItem(list, from, to),
      movesSets: true,
      movedTo: (i) => exerciseAfterMove(before, i, from, to),
      select: (_) => selectionAfterExerciseMoved(before, current, from, to),
    );
  }

  /// Moves the exercise or group that is block [from] of
  /// [grouping.groupBlocks] so it becomes block [to].
  void moveBlock(int from, int to) {
    final exercises = state.workout?.exercises;
    if (exercises == null) return;
    final blocks = grouping.groupBlocks(exercises);
    if (!_has(blocks, from) || !_has(blocks, to)) return;
    // A block's first exercise moved onto another block's first exercise
    // moves it whole, before or after that block.
    moveExercise(blocks[from].$1, blocks[to].$1);
  }

  void linkWithNext(int index) => _editExercises(
    (list) => _has(list, index) && grouping.canLinkWithNext(list, index)
        ? grouping.linkWithNext(list, index)
        : list,
  );

  void ungroup(int index) => _editExercises(
    (list) => _has(list, index) ? grouping.ungroup(list, index) : list,
  );

  /// What could replace exercise [index], best first; empty when it is no
  /// longer in the library. [owned] is the user's equipment.
  List<Exercise> alternatives(int index, Set<Equipment> owned) {
    final exercises = knownExercises;
    final id = state.workout?.exercises.elementAtOrNull(index)?.exerciseId;
    final exercise = exercises[id];
    return exercise == null
        ? const []
        : alternativesFor(exercise, exercises.values, owned: owned);
  }

  void setExerciseNote(int index, String text) =>
      _editExercise(index, (e) => e.copyWith(note: () => _note(text)));

  /// Removes the untouched warm-ups (nothing entered, not done) of
  /// exercise [index] when it has any warm-up; otherwise puts one empty
  /// warm-up per set of the user's scheme ([WarmupSettings.rampSteps])
  /// before its sets, as far as they fit. The exercise opens on its first
  /// undone set when it is the open one.
  void toggleWarmups(int index) {
    final settings = warmupSettings;
    final exercise = state.workout?.exercises.elementAtOrNull(index);
    if (settings == null || exercise == null) return;
    const untouched = WorkoutSet(type: SetType.warmup);
    final List<WorkoutSet> sets;
    if (exercise.sets.any((set) => set.isWarmup)) {
      sets = [
        for (final set in exercise.sets)
          if (set != untouched) set,
      ];
    } else {
      final room = WorkoutLimits.maxSets - exercise.sets.length;
      sets = [
        for (final _ in settings.rampSteps.take(room < 0 ? 0 : room)) untouched,
        ...exercise.sets,
      ];
    }
    if (sets.length == exercise.sets.length) return;
    final current = state.selection;
    _editExercise(
      index,
      (e) => e.copyWith(sets: sets),
      movesSets: true,
      select: (after) =>
          current?.exercise == index ? openedExercise(after, index) : current,
    );
  }

  /// A new empty set of [type] where [editing.newSetPosition] puts it,
  /// selected. Only rep-based exercises have drop sets; a duration one gets
  /// a normal set.
  void addSet(int index, SetType type) {
    final exercise = state.workout?.exercises.elementAtOrNull(index);
    if (exercise == null || exercise.sets.length >= WorkoutLimits.maxSets) {
      return;
    }
    final kind = type == SetType.drop && !exercise.loggingType.logsReps
        ? SetType.normal
        : type;
    final at = editing.newSetPosition(exercise, kind);
    _editExercise(
      index,
      (e) => e.copyWith(sets: [...e.sets]..insert(at, WorkoutSet(type: kind))),
      // A warm-up before other sets moves them.
      movesSets: at < exercise.sets.length,
      select: (_) => (exercise: index, set: at),
    );
  }

  void removeSet(SetRef ref) {
    final current = state.selection;
    _editExercise(
      ref.exercise,
      (e) => _has(e.sets, ref.set)
          ? e.copyWith(sets: [...e.sets]..removeAt(ref.set))
          : e,
      movesSets: true,
      select: (after) => selectionAfterSetRemoved(after, current, ref),
    );
  }

  /// [text] is in [unit]; blank clears it. See [RetypedWeights].
  void setWeight(SetRef ref, String text, WeightUnit unit) => _editSet(
    ref,
    (set, _) => set.copyWith(
      weightKg: () => _retyped.kg((ref, null), text, unit, set.weightKg),
    ),
  );

  void setReps(SetRef ref, String text) =>
      _editSet(ref, (set, _) => set.copyWith(reps: () => _whole(text)));

  /// In seconds.
  void setDuration(SetRef ref, String text) =>
      _editSet(ref, (set, _) => set.copyWith(durationS: () => _whole(text)));

  /// Moves the weight [steps] steps of [unit], from the suggestion while
  /// it is empty; see [steppedWeightKg].
  void stepWeight(SetRef ref, int steps, WeightUnit unit) => _editSet(
    ref,
    (set, _) => set.copyWith(
      weightKg: () => steppedWeightKg(
        set.weightKg,
        state.suggestion(ref).weightKg,
        steps,
        unit,
      ),
    ),
  );

  /// Moves the reps by [steps], from the suggestion while they are empty;
  /// see [steppedCount].
  void stepReps(SetRef ref, int steps) => _editSet(
    ref,
    (set, _) => set.copyWith(
      reps: () => steppedCount(
        set.reps,
        state.suggestion(ref).reps,
        steps,
        WorkoutLimits.maxReps,
      ),
    ),
  );

  /// Moves the seconds by [steps] times [durationStepS], from the
  /// suggestion while they are empty; see [steppedCount].
  void stepDuration(SetRef ref, int steps) => _editSet(
    ref,
    (set, _) => set.copyWith(
      durationS: () => steppedCount(
        set.durationS,
        state.suggestion(ref).durationS,
        steps * durationStepS,
        WorkoutLimits.maxDurationS,
      ),
    ),
  );

  /// Leaving [SetType.drop] removes the drops; only rep-based exercises have
  /// drop sets. A set that becomes or stops being a warm-up moves where
  /// [editing.retypedSetPosition] puts it, the selection following it.
  void setType(SetRef ref, SetType type) {
    final exercise = state.workout?.exercises.elementAtOrNull(ref.exercise);
    final set = exercise?.sets.elementAtOrNull(ref.set);
    if (exercise == null ||
        set == null ||
        set.type == type ||
        (type == SetType.drop && !exercise.loggingType.logsReps)) {
      return;
    }
    final changed = _checked(
      set.copyWith(
        type: type,
        drops: type == SetType.drop ? set.drops : const [],
      ),
      exercise.loggingType,
    );
    final to = editing.retypedSetPosition(exercise, ref.set, type);
    final current = state.selection;
    _editExercise(
      ref.exercise,
      (e) => e.copyWith(
        sets: [...e.sets]
          ..removeAt(ref.set)
          ..insert(to, changed),
      ),
      movesSets: to != ref.set,
      select: (_) => selectionAfterSetMoved(current, ref, to),
    );
  }

  /// Blank removes it.
  void setSetNote(SetRef ref, String text) =>
      _editSet(ref, (set, _) => set.copyWith(note: () => _note(text)));

  /// Null clears it.
  void setEffort(SetRef ref, EffortStep? step) =>
      _editSet(ref, (set, _) => set.withEffort(step));

  void addDrop(SetRef ref) => _editSet(
    ref,
    (set, _) =>
        set.type != SetType.drop || set.drops.length >= WorkoutLimits.maxDrops
        ? set
        : set.copyWith(drops: [...set.drops, const Drop()]),
  );

  void removeDrop(SetRef ref, int drop) {
    _retyped.clear();
    _editSet(
      ref,
      (set, _) => _has(set.drops, drop)
          ? set.copyWith(drops: [...set.drops]..removeAt(drop))
          : set,
    );
  }

  /// [text] is in [unit]; blank clears it. See [RetypedWeights].
  void setDropWeight(SetRef ref, int drop, String text, WeightUnit unit) =>
      _editDrop(
        ref,
        drop,
        (d) => d.copyWith(
          weightKg: () => _retyped.kg((ref, drop), text, unit, d.weightKg),
        ),
      );

  void setDropReps(SetRef ref, int drop, String text) =>
      _editDrop(ref, drop, (d) => d.copyWith(reps: () => _whole(text)));

  /// The set being typed in, as it was when that began.
  (SetRef, WorkoutSet)? _typedFrom;

  /// The typing in a box of set [ref] begins; see [typeWeight].
  void typingStarted(SetRef ref) => _typedFrom = hasSet(ref)
      ? (ref, state.workout!.exercises[ref.exercise].sets[ref.set])
      : null;

  /// The weight box of set [ref], or of its [drop], was typed to [value] in
  /// [unit], null once empty. Typing never unticks a done set: while the box
  /// is empty or holds a weight it could not have been done with, it has the
  /// one from before the typing, not a part of what was typed since.
  void typeWeight(SetRef ref, double? value, WeightUnit unit, {int? drop}) {
    final kg = value == null ? null : unit.toKg(value);
    final text = value?.toStringAsFixed(2) ?? '';
    _type(
      ref,
      drop,
      empty: kg == null,
      onSet: (set) => set.copyWith(weightKg: () => kg),
      onDrop: (drop) => drop.copyWith(weightKg: () => kg),
      store: () => drop == null
          ? setWeight(ref, text, unit)
          : setDropWeight(ref, drop, text, unit),
      setBack: (set, from) => set.copyWith(weightKg: () => from.weightKg),
      dropBack: (drop, from) => drop.copyWith(weightKg: () => from.weightKg),
    );
  }

  /// As [typeWeight], the reps or, of a timed set, the seconds.
  void typeCount(SetRef ref, int? value, {int? drop}) {
    final exercise = state.workout?.exercises.elementAtOrNull(ref.exercise);
    final timed = exercise?.loggingType.isDurationBased ?? false;
    final text = '${value ?? ''}';
    _type(
      ref,
      drop,
      empty: value == null,
      onSet: (set) => timed
          ? set.copyWith(durationS: () => value)
          : set.copyWith(reps: () => value),
      onDrop: (drop) => drop.copyWith(reps: () => value),
      store: () => drop != null
          ? setDropReps(ref, drop, text)
          : timed
          ? setDuration(ref, text)
          : setReps(ref, text),
      setBack: (set, from) =>
          set.copyWith(reps: () => from.reps, durationS: () => from.durationS),
      dropBack: (drop, from) => drop.copyWith(reps: () => from.reps),
    );
  }

  void _type(
    SetRef ref,
    int? drop, {
    required bool empty,
    required WorkoutSet Function(WorkoutSet set) onSet,
    required Drop Function(Drop drop) onDrop,
    required void Function() store,
    required WorkoutSet Function(WorkoutSet set, WorkoutSet from) setBack,
    required Drop Function(Drop drop, Drop from) dropBack,
  }) {
    if (!hasSet(ref)) return;
    if (_takesTyped(ref, drop, empty: empty, onSet: onSet, onDrop: onDrop)) {
      return store();
    }
    if (_typedFrom case (final typed, final from)
        when typed == ref && from.done) {
      if (drop == null) {
        _editSet(ref, (set, _) => setBack(set, from));
      } else if (from.drops.elementAtOrNull(drop) case final before?) {
        _editDrop(ref, drop, (d) => dropBack(d, before));
      }
    }
  }

  bool _takesTyped(
    SetRef ref,
    int? drop, {
    required bool empty,
    required WorkoutSet Function(WorkoutSet set) onSet,
    required Drop Function(Drop drop) onDrop,
  }) {
    final exercise = state.workout!.exercises[ref.exercise];
    final set = exercise.sets[ref.set];
    if (!set.done) return true;
    if (empty) return false;
    final typed = drop == null
        ? onSet(set)
        : set.copyWith(
            drops: [
              for (final (i, d) in set.drops.indexed) i == drop ? onDrop(d) : d,
            ],
          );
    return validateSet(typed, exercise.loggingType).isEmpty;
  }

  /// As [stepWeight], of a drop, which has no suggestion.
  void stepDropWeight(SetRef ref, int drop, int steps, WeightUnit unit) =>
      _editDrop(
        ref,
        drop,
        (d) => d.copyWith(
          weightKg: () => steppedWeightKg(d.weightKg, null, steps, unit),
        ),
      );

  /// As [stepReps], of a drop.
  void stepDropReps(SetRef ref, int drop, int steps) => _editDrop(
    ref,
    drop,
    (d) => d.copyWith(
      reps: () => steppedCount(d.reps, null, steps, WorkoutLimits.maxReps),
    ),
  );

  /// Whether the workout has the set [ref].
  bool hasSet(SetRef ref) =>
      state.workout?.exercises
          .elementAtOrNull(ref.exercise)
          ?.sets
          .elementAtOrNull(ref.set) !=
      null;

  /// Existing set [ref] ticked done with its empty values taken from
  /// [EditedWorkout.suggestion], or unticked; null when it still lacks
  /// values and cannot be ticked.
  WorkoutSet? toggledSet(SetRef ref) {
    final exercise = state.workout!.exercises[ref.exercise];
    final set = exercise.sets[ref.set];
    return set.done
        ? set.copyWith(done: false)
        : completeSet(set, exercise.loggingType, state.suggestion(ref));
  }

  /// Puts [toggled] (see [toggledSet]) in the place of [ref]; ticked done,
  /// the next set to do is selected, see [selectionAfterTick], else [ref].
  void applyToggled(SetRef ref, WorkoutSet toggled) => _replaceSet(
    ref,
    toggled,
    select: (after) => toggled.done ? selectionAfterTick(after, ref) : ref,
  );

  void _replaceSet(
    SetRef ref,
    WorkoutSet set, {
    SetSelection? Function(Workout after)? select,
  }) => _editExercise(
    ref.exercise,
    (e) => e.copyWith(
      sets: [for (final (i, s) in e.sets.indexed) i == ref.set ? set : s],
    ),
    select: select,
  );

  void _editDrop(SetRef ref, int drop, Drop Function(Drop drop) change) =>
      _editSet(
        ref,
        (set, _) => _has(set.drops, drop)
            ? set.copyWith(
                drops: [
                  for (final (i, d) in set.drops.indexed)
                    i == drop ? change(d) : d,
                ],
              )
            : set,
      );

  /// A done set that the change leaves invalid is no longer done.
  void _editSet(
    SetRef ref,
    WorkoutSet Function(WorkoutSet set, LoggingType type) change,
  ) {
    final exercise = state.workout?.exercises.elementAtOrNull(ref.exercise);
    final set = exercise?.sets.elementAtOrNull(ref.set);
    if (exercise == null || set == null) return;
    final type = exercise.loggingType;
    _replaceSet(ref, _checked(change(set, type), type));
  }

  /// [set], no longer done when it is not valid for [type].
  static WorkoutSet _checked(WorkoutSet set, LoggingType type) =>
      set.done && validateSet(set, type).isNotEmpty
      ? set.copyWith(done: false)
      : set;

  void _editExercise(
    int index,
    WorkoutExercise Function(WorkoutExercise exercise) change, {
    bool movesSets = false,
    SetSelection? Function(Workout after)? select,
  }) => _editExercises(
    (list) => [for (final (i, e) in list.indexed) i == index ? change(e) : e],
    movesSets: movesSets,
    select: select,
  );

  void _editExercises(
    List<WorkoutExercise> Function(List<WorkoutExercise> list) change, {
    bool movesSets = false,
    MovedTo? movedTo,
    SetSelection? Function(Workout after)? select,
  }) {
    if (movesSets) _retyped.clear();
    edit(
      (workout) => workout.copyWith(exercises: change(workout.exercises)),
      movesSets: movesSets,
      movedTo: movedTo,
      select: select,
    );
  }

  static bool _has(List<Object?> list, int index) =>
      index >= 0 && index < list.length;

  static String? _note(String text) => text.trim().isEmpty ? null : text;

  static int? _whole(String text) {
    final value = int.tryParse(text.trim());
    // Plain digits only: a grouping or decimal separator means the box was
    // filled with text this does not read, so the value is left unset.
    return value == null || value.abs() > 1000000 ? null : value;
  }
}
