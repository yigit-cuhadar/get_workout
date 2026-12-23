import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/effort.dart';
import '../domain/workout.dart';
import 'active_workout_cubit.dart';
import 'widgets/effort_chips.dart';
import 'workout_editor.dart';
import 'workout_help.dart';
import 'workout_text.dart';

/// How hard the last sets of the exercises just finished were: the sets
/// asked about from exercise [start] to before [end], a superset's or
/// circuit's together, each named then.
class FinishedEffort extends StatelessWidget {
  const FinishedEffort({
    super.key,
    required this.state,
    required this.cubit,
    required this.start,
    required this.end,
  });

  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final int start;
  final int end;

  /// Whether any of these is asked about in [state].
  static bool asked(ActiveWorkoutState state, int start, int end) =>
      [for (var i = start; i < end; i++) ?state.askedSet(i)].isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (scale, unit) = context.select(
      (SettingsCubit cubit) =>
          (cubit.state.settings.effortScale, cubit.state.settings.weightUnit),
    );
    final exercises = state.workout!.exercises;
    return EffortAsk(
      question: l10n.effortLastTitle(scale),
      onHelp: () => openWorkoutHelp(context),
      sets: [
        for (var i = start; i < end; i++)
          if (state.askedSet(i) case final ref?)
            EffortAskSet(
              line: end - start == 1
                  ? null
                  : '${groupItemLabel(exercises, i)} ${exercises[i].name}'
                        '${l10n.partSeparator}'
                        '${l10n.setWithUnitText(exercises[i].sets[ref.set], exercises[i].loggingType, unit)}',
              chips: _chips(context, state, cubit, ref),
            ),
      ],
    );
  }
}

/// How hard done set [ref] was, whichever set it is, in its options.
class SetEffortRow extends StatelessWidget {
  const SetEffortRow({
    super.key,
    required this.state,
    required this.cubit,
    required this.rated,
  });

  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetRef rated;

  @override
  Widget build(BuildContext context) => EffortAsk(
    question: AppLocalizations.of(context).effortAskTitle(
      context.select((SettingsCubit cubit) => cubit.state.settings.effortScale),
      state.workout!.exercises[rated.exercise],
      rated.set,
    ),
    onHelp: () => openWorkoutHelp(context),
    sets: [EffortAskSet(chips: _chips(context, state, cubit, rated))],
  );
}

/// The steps of the user's scale for set [ref] of the workout in [state].
EffortChips _chips(
  BuildContext context,
  ActiveWorkoutState state,
  ActiveWorkoutCubit cubit,
  SetRef ref,
) {
  final l10n = AppLocalizations.of(context);
  final scale = context.select(
    (SettingsCubit cubit) => cubit.state.settings.effortScale,
  );
  final steps = scale.steps;
  final set = state.workout!.exercises[ref.exercise].sets[ref.set];
  final chosen = scale.stepOf(set);
  return EffortChips(
    chips: [
      for (final step in steps)
        (
          label: l10n.effortStepLabel(step, scale),
          meaning: l10n.effortChipMeaning(step, scale),
        ),
    ],
    selected: chosen == null ? null : steps.indexOf(chosen),
    onSelected: (index) =>
        cubit.setEffort(ref, index == null ? null : steps[index]),
  );
}
