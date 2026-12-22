import '../../../core/grouping.dart';
import 'effort.dart';
import 'rest.dart';
import 'workout.dart';

/// The exercise open while a workout is logged and its selected set; [set]
/// is null while the exercise has no set.
typedef SetSelection = ({int exercise, int? set});

/// What is selected in [workout]: [picked] while it still points into it,
/// else the next set to do (see [nextSet]), else the first exercise opened
/// as [openedExercise] opens it; null without exercises.
SetSelection? resolveSelection(Workout? workout, SetSelection? picked) {
  if (workout == null || workout.exercises.isEmpty) return null;
  if (picked != null && _points(workout, picked)) return picked;
  return nextSet(workout, null) ?? openedExercise(workout, 0);
}

bool _points(Workout workout, SetSelection selection) {
  final sets = workout.exercises.elementAtOrNull(selection.exercise)?.sets;
  if (sets == null) return false;
  final set = selection.set;
  return set == null ? sets.isEmpty : set >= 0 && set < sets.length;
}

/// Exercise [index] opened: its first set not done, else its last.
SetSelection openedExercise(Workout workout, int index) {
  final sets = workout.exercises[index].sets;
  final undone = sets.indexWhere((set) => !set.done);
  return (
    exercise: index,
    set: undone >= 0
        ? undone
        : sets.isEmpty
        ? null
        : sets.length - 1,
  );
}

/// After [ticked] was ticked done in [workout]: the next set to do, in the
/// order supersets and circuits go round in, which opens the next exercise
/// once this one is done; [ticked] itself when every set is done.
SetSelection selectionAfterTick(Workout workout, SetRef ticked) =>
    nextSet(workout, ticked) ?? ticked;

/// After set [moved] was moved to position [to] of its exercise: [current]
/// where its set went.
SetSelection? selectionAfterSetMoved(
  SetSelection? current,
  SetRef moved,
  int to,
) {
  final set = current?.set;
  if (current == null || set == null || current.exercise != moved.exercise) {
    return current;
  }
  if (set == moved.set) return (exercise: current.exercise, set: to);
  final without = set > moved.set ? set - 1 : set;
  return (
    exercise: current.exercise,
    set: without >= to ? without + 1 : without,
  );
}

/// After set [removed] was removed: [current] where it moved to, or, when
/// it was the removed one, the set that took its place, else the one
/// before it, else none of the emptied exercise.
SetSelection? selectionAfterSetRemoved(
  Workout after,
  SetSelection? current,
  SetRef removed,
) {
  final set = current?.set;
  if (current == null || set == null || current.exercise != removed.exercise) {
    return current;
  }
  if (set < removed.set) return current;
  if (set > removed.set) return (exercise: current.exercise, set: set - 1);
  final count = after.exercises[removed.exercise].sets.length;
  return (
    exercise: current.exercise,
    set: count == 0 ? null : (set < count ? set : count - 1),
  );
}

/// After exercise [removed] was removed: [current] where it moved to; null,
/// the next set to do, when it was the removed one.
SetSelection? selectionAfterExerciseRemoved(
  SetSelection? current,
  int removed,
) {
  if (current == null) return null;
  final to = exerciseAfterRemoval(current.exercise, removed);
  return to == null ? null : (exercise: to, set: current.set);
}

/// Where exercise [index] went once the one at [removed] was removed; null
/// for that one.
int? exerciseAfterRemoval(int index, int removed) => index == removed
    ? null
    : index < removed
    ? index
    : index - 1;

/// After the exercise at [from] of [before] was moved to [to] as
/// [moveItem] moves it (a group moving as one): [current] where its
/// exercise went.
SetSelection? selectionAfterExerciseMoved(
  List<WorkoutExercise> before,
  SetSelection? current,
  int from,
  int to,
) => current == null
    ? null
    : (
        exercise: exerciseAfterMove(before, current.exercise, from, to),
        set: current.set,
      );

/// Where exercise [index] of [before] went once the one at [from] was moved
/// to [to] as [moveItem] moves it.
int exerciseAfterMove(
  List<WorkoutExercise> before,
  int index,
  int from,
  int to,
) => moveItem(
  [for (final (i, exercise) in before.indexed) _Position(i, exercise.group)],
  from,
  to,
).indexWhere((position) => position.index == index);

/// After exercises were added to [before], making [after]: the first one
/// added opened when [before] had no set left to do, else [current].
SetSelection? selectionAfterExercisesAdded(
  Workout before,
  Workout after,
  SetSelection? current,
) {
  final added = before.exercises.length;
  if (after.exercises.length == added || nextSet(before, null) != null) {
    return current;
  }
  return openedExercise(after, added);
}

/// An exercise's place before a move, carried through it.
class _Position implements Groupable<_Position> {
  const _Position(this.index, this.group);

  final int index;
  @override
  final String? group;

  @override
  _Position withGroup(String? group) => _Position(index, group);
}

/// Whether [ref] is a done working set of [workout]: one that has an
/// effort (warm-ups are not rated).
bool _rated(Workout? workout, SetRef ref) {
  final set = workout?.exercises
      .elementAtOrNull(ref.exercise)
      ?.sets
      .elementAtOrNull(ref.set);
  return set != null && set.done && !set.isWarmup;
}

/// Where an edit put each exercise, null for one it removed.
typedef MovedTo = int? Function(int exercise);

/// Whose effort is asked once an edit made [after] of [before], where
/// [asking] was: the exercises it finished, by a tick or by taking away the
/// last undone set, with renewed true; else those of [asking] that are
/// left. An exercise is finished once none of its working sets is to do, in
/// a superset or circuit none of the group's, which is then asked as a
/// whole. Finishing again what is rated already leaves an open question.
({List<int> asking, bool renewed}) effortAsked(
  Workout before,
  Workout after,
  List<int> asking, {
  MovedTo? movedTo,
}) {
  int? to(int exercise) => movedTo == null ? exercise : movedTo(exercise);
  final left = [for (final i in asking) ?to(i)]..sort();
  final finished = {
    for (var i = 0; i < before.exercises.length; i++)
      if (_finishedWith(before, i) == null)
        if (to(i) case final at?) ...?_finishedWith(after, at),
  }.toList()..sort();
  final renewed =
      finished.isNotEmpty &&
      (unratedSet(after, finished) != null || unratedSet(after, left) == null);
  return (asking: renewed ? finished : left, renewed: renewed);
}

/// The exercises of the group of [exercise] that have working sets, once
/// all of these are done, else null.
List<int>? _finishedWith(Workout workout, int exercise) {
  final exercises = workout.exercises;
  final (start, end) = groupRange(exercises, exercise);
  final working = [
    for (var i = start; i < end; i++)
      if (exercises[i].sets.any((set) => !set.isWarmup)) i,
  ];
  return working.every((i) => _lastRated(workout, i) != null) ? working : null;
}

/// The first set asked about in [asking] that has no effort yet.
SetRef? unratedSet(Workout? workout, List<int> asking) {
  for (final exercise in asking) {
    final ref = questionSet(workout, asking, exercise);
    if (ref != null && !workout!.exercises[exercise].sets[ref.set].hasEffort) {
      return ref;
    }
  }
  return null;
}

/// The set the effort question of [exercise] is about, its last working
/// one; null when it is not among those [asking] or a working set of it is
/// to do again.
SetRef? questionSet(Workout? workout, List<int> asking, int exercise) =>
    asking.contains(exercise) ? _lastRated(workout, exercise) : null;

/// The last working set of [exercise] once all of them are done, else null.
SetRef? _lastRated(Workout? workout, int exercise) {
  final sets = workout?.exercises.elementAtOrNull(exercise)?.sets;
  if (sets == null || sets.any((set) => !set.isWarmup && !set.done)) {
    return null;
  }
  final last = sets.lastIndexWhere((set) => !set.isWarmup);
  return last < 0 ? null : (exercise: exercise, set: last);
}

/// The set whose effort row the set bar shows under its values: the
/// selected set when it is done and not a warm-up; never an undone set.
SetRef? effortRowSet(Workout? workout, SetSelection? selection) {
  final index = selection?.set;
  if (selection == null || index == null) return null;
  final ref = (exercise: selection.exercise, set: index);
  return _rated(workout, ref) ? ref : null;
}
