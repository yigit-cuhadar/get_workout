import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../programs/domain/program.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/rest.dart';
import '../domain/set_logging.dart';
import '../domain/workout.dart';
import 'active_workout_cubit.dart';
import 'keep_in_view.dart';
import 'log_set.dart';
import 'set_options_sheet.dart';
import 'set_typing.dart';
import 'stopwatch_cubit.dart';
import 'widgets/large_text.dart';
import 'widgets/set_bubble.dart';
import 'widgets/set_row.dart';
import 'widgets/value_box.dart';
import 'workout_editor_view.dart';
import 'workout_text.dart';

/// The sets of the exercises from [start] to before [end] as [SetRow]s,
/// under their columns' names and with a way to add one: an exercise's in
/// order, a superset's or circuit's round by round after its warm-ups. The
/// columns are named again where the next row records something else.
class SetRows extends StatelessWidget {
  const SetRows({
    super.key,
    required this.state,
    required this.cubit,
    required this.typing,
    required this.places,
    required this.start,
    required this.end,
  });

  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;
  final WorkoutPlaces places;
  final int start;
  final int end;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final exercises = state.workout!.exercises;
    final grouped = end - start > 1;
    final open = state.openSet;
    final children = <Widget>[];
    List<String>? columns;
    // The row before draws no line for the next one: it is the open one, or
    // there is none.
    var plain = true;

    void add(SetRef ref) {
      final type = exercises[ref.exercise].loggingType;
      final names = _columns(l10n, type, unit);
      if (columns?.join('\n') != names.join('\n')) {
        columns = names;
        plain = true;
        children.add(SetRowHeader(last: l10n.workoutColumnLast, values: names));
      }
      children.add(
        KeyedSubtree(
          key: places.row(ref),
          child: _Row(
            ref: ref,
            state: state,
            cubit: cubit,
            typing: typing,
            unit: unit,
            open: ref == open,
            divided: !plain,
            letter: grouped ? groupItemLabel(exercises, ref.exercise) : null,
          ),
        ),
      );
      plain = ref == open;
    }

    if (!grouped) {
      for (var set = 0; set < exercises[start].sets.length; set++) {
        add((exercise: start, set: set));
      }
    } else {
      for (var i = start; i < end; i++) {
        for (final (j, set) in exercises[i].sets.indexed) {
          if (set.isWarmup) add((exercise: i, set: j));
        }
      }
      final rounds = groupRounds(exercises, start);
      for (var round = 0; round < rounds; round++) {
        // The names stand over the first round, not between it and its rows.
        if (columns == null) {
          columns = _columns(l10n, exercises[start].loggingType, unit);
          children.add(
            SetRowHeader(last: l10n.workoutColumnLast, values: columns!),
          );
        }
        children.add(SetRoundLabel(l10n.roundTitle(round + 1)));
        plain = true;
        for (var i = start; i < end; i++) {
          if (workingSet(exercises[i], round) case final set?) {
            add((exercise: i, set: set));
          }
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...children,
        ..._adds(context, l10n, divided: !plain),
      ],
    );
  }

  List<Widget> _adds(
    BuildContext context,
    AppLocalizations l10n, {
    required bool divided,
  }) {
    final exercises = state.workout!.exercises;
    final room = [
      for (var i = start; i < end; i++)
        if (exercises[i].sets.length < WorkoutLimits.maxSets) i,
    ];
    SetRowAdd button(int exercise, {required bool divided}) => SetRowAdd(
      label: end - start == 1
          ? l10n.workoutAddSet
          : l10n.workoutAddSetOf(groupItemLabel(exercises, exercise)),
      divided: divided,
      onPressed: () => addSetOfKind(context, cubit, exercise),
    );
    final beside = isLargeText(context) ? 1 : 2;
    return [
      for (var i = 0; i < room.length; i += beside)
        Row(
          children: [
            for (final exercise in room.skip(i).take(beside))
              Expanded(child: button(exercise, divided: divided && i == 0)),
          ],
        ),
    ];
  }

  List<String> _columns(
    AppLocalizations l10n,
    LoggingType type,
    WeightUnit unit,
  ) => [
    if (type.logsWeight)
      // A load shows its "+" itself; help would look like one.
      type == LoggingType.assistedBodyweight
          ? l10n.weightLabel(type, unit)
          : l10n.weightUnitLabel(unit),
    if (type.isDurationBased)
      l10n.workoutColumnSeconds
    else
      l10n.workoutColumnReps,
  ];
}

/// Set [ref] as a [SetRow]. While its stopwatch runs only this row follows
/// it by the second.
class _Row extends StatelessWidget {
  const _Row({
    required this.ref,
    required this.state,
    required this.cubit,
    required this.typing,
    required this.unit,
    required this.open,
    required this.divided,
    required this.letter,
  });

  final SetRef ref;
  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;
  final WeightUnit unit;
  final bool open;
  final bool divided;

  /// Its exercise's place in a superset or circuit.
  final String? letter;

  @override
  Widget build(BuildContext context) {
    if (state.stopwatch?.set != ref) return _build(context);
    return BlocBuilder<StopwatchCubit, StopwatchState>(
      buildWhen: (before, after) => before.seconds != after.seconds,
      builder: (context, timing) => _build(
        context,
        running: AppLocalizations.of(context)
            .elapsedText(Duration(seconds: timing.seconds)),
      ),
    );
  }

  Widget _build(BuildContext context, {String? running}) {
    final l10n = AppLocalizations.of(context);
    final exercise = state.workout!.exercises[ref.exercise];
    final set = exercise.sets[ref.set];
    final type = exercise.loggingType;
    final hint = state.suggestion(ref);
    final last = state.lastTime(ref);
    final letter = this.letter;
    final refused = !set.done && state.invalidSet == ref
        ? refusedValues(state, ref)
        : const <TypedValue>[];
    final firstTime =
        state.stats.containsKey(exercise.exerciseId) &&
        state.stats[exercise.exerciseId]?.last == null;
    final name = l10n.setBubbleLabel(exercise, ref.set);
    String led(String text) =>
        letter == null ? text : '$letter${l10n.partSeparator}$text';
    return SetRow(
      label: letter == null || set.isWarmup
          ? l10n.setLabel(exercise, ref.set)
          : set.type == SetType.drop
          ? '$letter$dropMark'
          : letter,
      semanticLabel: letter == null ? name : '${exercise.name}, $name',
      last: set.isWarmup
          ? led(l10n.workoutSetWarmup)
          : l10n.lastTimeColumn(exercise, ref.set, last, unit),
      lastStacked: set.isWarmup
          ? led(l10n.workoutSetWarmup)
          : l10n.lastTimeStacked(exercise, ref.set, last, unit),
      warmup: set.isWarmup,
      done: set.done,
      open: open,
      divided: divided,
      labels: SetRowLabels(
        log: l10n.workoutLogSet,
        notDone: l10n.workoutNotDone,
        options: l10n.workoutSetOptions,
        start: l10n.stopwatchStart,
        addDrop: l10n.workoutAddDrop,
        removeDrop: l10n.workoutRemoveDrop,
      ),
      onOptions: () {
        if (!cubit.canEdit) return;
        typing.stop();
        showSetOptions(context, cubit, ref);
      },
      onSelect: () => cubit.selectSet(ref),
      onToggle: () => logSet(context, typing, ref),
      onStart: type.isDurationBased && state.stopwatch == null
          ? () {
              typing.stop();
              cubit.startStopwatch(ref);
            }
          : null,
      running: running,
      values: _values(
        l10n,
        type,
        weightKg: set.weightKg,
        count: type.isDurationBased ? set.durationS : set.reps,
        hintKg: hint.weightKg,
        hintCount: type.isDurationBased ? hint.durationS : hint.reps,
        done: set.done,
        refused: refused,
      ),
      drops: [
        for (final (i, drop) in set.drops.indexed)
          SetRowDrop(
            label: l10n.workoutDrop(i + 1),
            values: _values(
              l10n,
              type,
              drop: i,
              weightKg: drop.weightKg,
              count: drop.reps,
              done: set.done,
              refused: refused,
            ),
            onRemove: () => cubit.removeDrop(ref, i),
          ),
      ],
      onAddDrop:
          set.type == SetType.drop && set.drops.length < WorkoutLimits.maxDrops
          ? () => cubit.addDrop(ref)
          : null,
      note: switch (set.note) {
        final note? => l10n.workoutNoteLine(note),
        null => null,
      },
      hint:
          firstTime &&
              type.logsWeight &&
              !type.weightOptional &&
              set.weightKg == null &&
              hint.weightKg == null
          ? l10n.workoutFirstTimeHint(l10n.weightUnitLabel(unit))
          : null,
      error: refused.isEmpty ? null : l10n.workoutSetInvalid,
    );
  }

  /// The set's or its [drop]'s weight, stored in kilos and typed as the unit
  /// shows it, and its reps or seconds.
  List<SetRowValue> _values(
    AppLocalizations l10n,
    LoggingType type, {
    int? drop,
    required double? weightKg,
    required int? count,
    double? hintKg,
    int? hintCount,
    required bool done,
    required List<TypedValue> refused,
  }) {
    double? shown(double? kg) => kg == null ? null : unit.shownFromKg(kg);
    // Screen readers hear which drop it is.
    String named(String name) =>
        drop == null ? name : '${l10n.workoutDrop(drop + 1)}, $name';
    void startTyping(TypedValue value) {
      if (!cubit.canEdit) return;
      cubit.selectSet(ref);
      typing.start(value);
    }

    final weight = (set: ref, drop: drop, count: false);
    final counted = (set: ref, drop: drop, count: true);
    final unitLabel = l10n.weightUnitLabel(unit);
    final countLabel = type.isDurationBased
        ? l10n.workoutColumnSeconds
        : l10n.workoutColumnReps;
    return [
      if (type.logsWeight)
        SetRowValue(
          value: shown(weightKg),
          hint: shown(hintKg),
          unit: unitLabel,
          name: named(switch (type) {
            LoggingType.weightedBodyweight => l10n.setPanelAdded(unitLabel),
            LoggingType.assistedBodyweight => l10n.setPanelAssist(unitLabel),
            _ => unitLabel,
          }),
          decimal: true,
          signed: type == LoggingType.weightedBodyweight,
          missing: !done && !type.weightOptional && hintKg == null,
          invalid: refused.contains(weight),
          focusNode: open ? typing.nodeOf(weight) : null,
          onChanged: (value) => cubit.typeWeight(ref, value, unit, drop: drop),
          onOpen: () => startTyping(weight),
        ),
      SetRowValue(
        value: count?.toDouble(),
        hint: hintCount?.toDouble(),
        unit: countLabel,
        name: named(type.isDurationBased ? countLabel : l10n.workoutReps),
        missing: !done && hintCount == null,
        invalid: refused.contains(counted),
        focusNode: open ? typing.nodeOf(counted) : null,
        onChanged: (value) => cubit.typeCount(ref, value?.toInt(), drop: drop),
        onOpen: () => startTyping(counted),
      ),
    ];
  }
}
