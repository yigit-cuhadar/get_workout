import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../programs/domain/program.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/set_logging.dart';
import '../domain/workout.dart';
import 'active_workout_cubit.dart';
import 'set_typing.dart';
import 'widgets/tap_pause.dart';

/// The values of set [ref] that keep it from being logged as it stands in
/// [state]: missing without a suggestion, or out of range.
List<TypedValue> refusedValues(ActiveWorkoutState state, SetRef ref) {
  final exercise = state.workout!.exercises[ref.exercise];
  final type = exercise.loggingType;
  final set = filledSet(exercise.sets[ref.set], type, state.suggestion(ref));
  return [
    for (final (drop, values) in [
      (null, set),
      for (final (i, drop) in set.drops.indexed)
        (i, WorkoutSet(weightKg: drop.weightKg, reps: drop.reps)),
    ])
      ...switch (validateSet(values.copyWith(drops: const []), type)) {
        final issues => [
          if (issues.contains(SetIssue.weightMissing) ||
              issues.contains(SetIssue.weightOutOfRange))
            (set: ref, drop: drop, count: false),
          if (issues.contains(SetIssue.repsMissing) ||
              issues.contains(SetIssue.repsOutOfRange) ||
              issues.contains(SetIssue.durationMissing) ||
              issues.contains(SetIssue.durationOutOfRange))
            (set: ref, drop: drop, count: true),
        ],
      },
  ];
}

/// Logs set [ref] with what its boxes show, or takes a done one back. A
/// weight far above the set before it asks first (see
/// [implausibleWeightReference]); a value that cannot be logged opens the
/// keyboard in its box instead. Once logged, taps rest a moment
/// ([TapPause]).
Future<void> logSet(BuildContext context, SetTyping typing, SetRef ref) async {
  final cubit = context.read<ActiveWorkoutCubit>();
  final pause = TapPause.of(context);
  if (!cubit.canEdit || !cubit.hasSet(ref)) return;
  final state = cubit.state;
  final exercise = state.workout!.exercises[ref.exercise];
  final set = exercise.sets[ref.set];
  if (set.done) {
    typing.stop();
    cubit.toggleDone(ref);
    return;
  }
  if (refusedValues(state, ref).firstOrNull case final refused?) {
    cubit.toggleDone(ref);
    typing.start(refused);
    return;
  }
  typing.stop();
  final kg = exercise.loggingType.logsWeight
      ? set.weightKg ?? state.suggestion(ref).weightKg
      : null;
  final reference = kg == null
      ? null
      : implausibleWeightReference(
          exercise,
          ref.set,
          kg,
          lastTime: state.lastTime(ref),
        );
  if (kg != null && reference != null) {
    final unit = context.read<SettingsCubit>().state.settings.weightUnit;
    if (!await _confirmWeight(context, kg, reference, unit)) return;
    // Asked about what is no longer there, as after a change of user.
    if (cubit.state.workout?.exercises != state.workout!.exercises) return;
  }
  cubit.toggleDone(ref);
  if (pause.mounted) pause.start();
}

Future<bool> _confirmWeight(
  BuildContext context,
  double kg,
  double referenceKg,
  WeightUnit unit,
) async {
  final l10n = AppLocalizations.of(context);
  final weight = l10n.liftedWeightText(kg, unit);
  final confirmed = await showForgeDialog<bool>(
    context: context,
    builder: (dialog) => ForgeDialog(
      title: l10n.workoutWeightCheckTitle(weight),
      message: l10n.workoutWeightCheckBody(
        l10n.liftedWeightText(referenceKg, unit),
      ),
      action: ForgeButton(
        label: l10n.workoutWeightCheckLog(weight),
        onPressed: () => Navigator.pop(dialog, true),
      ),
      cancel: ForgeButton(
        label: l10n.workoutWeightCheckFix,
        variant: ForgeButtonVariant.secondary,
        onPressed: () => Navigator.pop(dialog, false),
      ),
    ),
  );
  return confirmed ?? false;
}
