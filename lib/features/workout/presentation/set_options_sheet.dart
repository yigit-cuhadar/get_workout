import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../calculators/domain/calculation.dart';
import '../../calculators/presentation/calculator_format.dart';
import '../../calculators/presentation/plates_sheet.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/set_logging.dart';
import '../domain/workout.dart';
import '../domain/workout_editing.dart' as editing;
import 'active_workout_cubit.dart';
import 'effort_views.dart';
import 'widgets/plates_row.dart';
import 'widgets/set_type_menu.dart';
import 'workout_editor_view.dart';
import 'workout_text.dart';

/// Opens the options of set [ref] of the workout of [cubit]: its plates,
/// the effort of a done working set, its kind, its note and its removal.
/// Every change applies at once.
Future<void> showSetOptions(
  BuildContext context,
  ActiveWorkoutCubit cubit,
  SetRef ref,
) => showForgeBottomSheet<void>(
  context: context,
  builder: (_) => _SetOptions(cubit: cubit, opened: ref),
);

/// Stays with its set when a change of kind moves it, and closes when the
/// set or its workout is gone.
class _SetOptions extends StatefulWidget {
  const _SetOptions({required this.cubit, required this.opened});

  final ActiveWorkoutCubit cubit;
  final SetRef opened;

  @override
  State<_SetOptions> createState() => _SetOptionsState();
}

class _SetOptionsState extends State<_SetOptions> {
  late SetRef _ref = widget.opened;
  late final _workoutId = widget.cubit.state.workout?.id;

  /// The set as last seen, still shown while the sheet closes over its end.
  late ActiveWorkoutState _shown = widget.cubit.state;

  /// Removed here, so another set may stand at [_ref] while the sheet closes.
  bool _removed = false;

  bool _has(ActiveWorkoutState state) {
    final workout = state.workout;
    return !_removed &&
        workout != null &&
        workout.id == _workoutId &&
        state.status == WorkoutStatus.active &&
        workout.exercises
                .elementAtOrNull(_ref.exercise)
                ?.sets
                .elementAtOrNull(_ref.set) !=
            null;
  }

  void _setType(WorkoutExercise exercise, SetType type) {
    final to = editing.retypedSetPosition(exercise, _ref.set, type);
    final ref = _ref;
    _ref = (exercise: ref.exercise, set: to);
    widget.cubit.setType(ref, type);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = widget.cubit;
    return BlocConsumer<ActiveWorkoutCubit, ActiveWorkoutState>(
      bloc: cubit,
      listenWhen: (_, state) => !_has(state),
      listener: (context, _) {
        if (ModalRoute.of(context) case final route? when route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      },
      buildWhen: (_, state) => _has(state),
      builder: (context, state) {
        if (_has(state)) _shown = state;
        final exercise = _shown.workout!.exercises[_ref.exercise];
        final set = exercise.sets[_ref.set];
        final last = _shown.lastTime(_ref);
        return ForgeBottomSheet(
          title: l10n.setToDo(exercise, _ref.set),
          // Whole, as its row has no room for the drops.
          subtitle: last == null
              ? null
              : l10n.workoutLastTimeSet(
                  l10n.setWithDropsText(
                    last,
                    exercise.loggingType,
                    context.select(
                      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
                    ),
                  ),
                ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                ?_plates(
                  context,
                  cubit,
                  exercise,
                  set.weightKg ?? _shown.suggestion(_ref).weightKg,
                ),
                if (set.done && !set.isWarmup)
                  SetEffortRow(state: _shown, cubit: cubit, rated: _ref),
                SetTypeList(
                  types: [
                    for (final type in exercise.loggingType.setTypes)
                      SetTypeMenuItem(
                        label: l10n.setTypeLabel(type),
                        bubble: l10n.setLabelAs(exercise, _ref.set, type),
                        warmup: type == SetType.warmup,
                        current: type == set.type,
                        onTap: () => _setType(exercise, type),
                      ),
                  ],
                ),
                NoteField(
                  initial: set.note,
                  label: l10n.workoutSetNote,
                  hint: l10n.workoutNoteHint,
                  maxLength: WorkoutLimits.maxSetNoteLength,
                  onChanged: (text) => cubit.setSetNote(_ref, text),
                ),
                ListRow(
                  title: l10n.workoutRemoveSet,
                  leading: ForgeIcon(
                    ForgeIcons.delete,
                    color: ForgeStyle.of(context).colors.danger,
                  ),
                  destructive: true,
                  onTap: () {
                    _removed = true;
                    Navigator.pop(context);
                    cubit.removeSet(_ref);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The plates for [kg] on the user's bar of the kind [exercise] is done
/// with, for a weight that goes on one: locked for a free user, nothing
/// while Premium is unknown or the user turned them off. The workout keeps
/// no equipment, so the exercise is looked up in the catalogue.
Widget? _plates(
  BuildContext context,
  ActiveWorkoutCubit cubit,
  WorkoutExercise exercise,
  double? kg,
) {
  final settings = context.select(
    (SettingsCubit cubit) => cubit.state.settings,
  );
  final bar = context.select(
    (ExerciseCatalogueCubit catalogue) => switch (catalogue.state) {
      CatalogueReady(:final exercises) =>
        exercises
            .where((known) => known.id == exercise.exerciseId)
            .firstOrNull
            ?.loadedBar,
      _ => null,
    },
  );
  final status = context.watchPremium();
  final type = exercise.loggingType;
  if (!settings.platesInWorkout ||
      bar == null ||
      kg == null ||
      type != LoggingType.weightReps && type != LoggingType.weightDuration ||
      status == PremiumStatus.unknown) {
    return null;
  }
  if (status == PremiumStatus.free) {
    return PlatesRow.locked(
      onTap: () => context.unlockPremium(PremiumFeature.plates),
    );
  }
  final l10n = AppLocalizations.of(context);
  final format = CalculatorFormat(
    l10n,
    weightUnit: settings.weightUnit,
    lengthUnit: settings.lengthUnit,
  );
  final barKg = settings.barWeightKgFor(bar);
  final barText = format.weight(barKg, maxDecimals: 2);
  switch (cubit.loadPlates(kg, barKg: barKg, plates: settings.plates)) {
    case Calculated(:final value):
      final stacks = format.plateStacks(value);
      final plates = [
        for (final stack in stacks)
          for (var i = 0; i < stack.count; i++) stack.short,
      ].join(' + ');
      return PlatesRow(
        plates: stacks,
        title: stacks.isEmpty
            ? l10n.platesNone
            : l10n.platesStripTitle(
                format.weight((value.totalKg - barKg) / 2, maxDecimals: 2),
              ),
        summary: switch ((stacks.isEmpty, value.exact)) {
          (true, _) => l10n.platesStripBarOnly(barText),
          (false, true) => l10n.platesStripSummary(plates, barText),
          (false, false) => l10n.platesStripSummaryClosest(
            plates,
            barText,
            format.weight(value.totalKg, maxDecimals: 2),
          ),
        },
        onTap: () => showPlatesSheet(
          context,
          load: value,
          targetKg: kg,
          barKg: barKg,
          settings: settings,
        ),
      );
    case Rejected(problem: CalculatorProblem.targetBelowBar):
      return PlatesRow(
        plates: const [],
        title: l10n.platesLighterThanBar(barText),
      );
    case _:
      return null;
  }
}
