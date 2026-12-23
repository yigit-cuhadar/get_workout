import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../programs/domain/program.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/rest.dart';
import '../domain/set_logging.dart';
import '../domain/set_stopwatch.dart';
import '../domain/workout.dart';
import 'active_workout_cubit.dart';
import 'log_set.dart';
import 'rest_timer_cubit.dart';
import 'set_typing.dart';
import 'stopwatch_cubit.dart';
import 'widgets/step_bar.dart';
import 'widgets/tap_pause.dart';
import 'widgets/workout_bottom_bar.dart';
import 'workout_editor.dart';
import 'workout_text.dart';

/// The bottom of the workout page: over the keyboard the steps of the value
/// typed; else the running stopwatch, the rest, or once every set is done
/// Finish workout ([onFinish]), in this order; else nothing. Only this
/// follows the rest by the second.
class WorkoutBottom extends StatelessWidget {
  const WorkoutBottom({
    super.key,
    required this.state,
    required this.cubit,
    required this.typing,
    required this.left,
    required this.onTouched,
    required this.onFinish,
  });

  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;

  /// The set to do that was left to correct a done one, null for none.
  final SetRef? left;

  /// A touch anywhere on it, but for the second one of a double tap on Log.
  final VoidCallback onTouched;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    return Listener(
      onPointerDown: (_) {
        if (!TapPause.of(context).paused) onTouched();
      },
      child: ListenableBuilder(
        listenable: typing,
        builder: (context, _) => BlocBuilder<RestTimerCubit, RestTimerState>(
          buildWhen: (previous, current) =>
              previous.phase != current.phase ||
              previous.remainingS != current.remainingS ||
              previous.totalS != current.totalS,
          builder: (context, rest) {
            final typed = typing.typed;
            final set = typed == null
                ? null
                : state.workout!.exercises
                      .elementAtOrNull(typed.set.exercise)
                      ?.sets
                      .elementAtOrNull(typed.set.set);
            return typed != null &&
                    set != null &&
                    (typed.drop ?? -1) < set.drops.length
                ? _steps(context, typed, set, unit, rest)
                : _bar(context, unit, rest);
          },
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, WeightUnit unit, RestTimerState rest) {
    final l10n = AppLocalizations.of(context);
    final workout = state.workout!;
    if (state.stopwatch case final stopwatch?) {
      return _Stopwatch(
        stopwatch: stopwatch,
        detail: l10n.stopwatchBarText(
          workout.exercises[stopwatch.set.exercise],
          stopwatch.set.set,
        ),
        cubit: cubit,
        typing: typing,
      );
    }
    if (rest.phase != RestPhase.none) {
      final after = state.rest?.after;
      final next = l10n.restBarText(
        workout,
        nextSet(workout, after),
        after,
        state.selection?.exercise,
        state.suggestion,
        unit,
      );
      return rest.phase == RestPhase.over
          ? RestBar.over(
              time: l10n.elapsedText(Duration.zero),
              over: l10n.restOver,
              next: next.title,
            )
          : RestBar(
              time: _time(l10n, rest),
              progress: rest.progress,
              next: next.title,
              values: next.values,
              addTimeLabel: l10n.restAdd(restExtension.inSeconds),
              onAddTime: cubit.extendRest,
              skipLabel: l10n.lockScreenRestSkip,
              onSkip: cubit.skipRest,
            );
    }
    return !workout.hasUndoneSets && workout.doneSetCount > 0
        ? FinishBar(
            label: l10n.workoutFinishWorkout,
            loading: state.status == WorkoutStatus.finishing,
            onFinish: onFinish,
          )
        : const SizedBox(width: double.infinity);
  }

  static String _time(AppLocalizations l10n, RestTimerState rest) =>
      l10n.elapsedText(Duration(seconds: rest.remainingS));

  Widget _steps(
    BuildContext context,
    TypedValue typed,
    WorkoutSet set,
    WeightUnit unit,
    RestTimerState rest,
  ) {
    final l10n = AppLocalizations.of(context);
    final type = state.workout!.exercises[typed.set.exercise].loggingType;
    final timed = type.isDurationBased;
    final hint = state.suggestion(typed.set);
    final ref = typed.set;
    final drop = typed.drop;
    final dropped = drop == null ? null : set.drops[drop];
    final double now;
    final double least;
    final double most;
    final double step;
    final ValueChanged<int> onStep;
    if (!typed.count) {
      final kg = dropped == null
          ? set.weightKg ?? hint.weightKg
          : dropped.weightKg;
      now = kg ?? 0;
      (least, most) = (0, WorkoutLimits.maxWeightKg.toDouble());
      step = unit.weightStep;
      onStep = (steps) => drop == null
          ? cubit.stepWeight(ref, steps, unit)
          : cubit.stepDropWeight(ref, drop, steps, unit);
    } else {
      final count = dropped != null
          ? dropped.reps
          : timed
          ? set.durationS ?? hint.durationS
          : set.reps ?? hint.reps;
      now = (count ?? 0).toDouble();
      least = 1;
      most = (timed ? WorkoutLimits.maxDurationS : WorkoutLimits.maxReps)
          .toDouble();
      step = timed ? durationStepS.toDouble() : 1;
      onStep = (steps) => drop != null
          ? cubit.stepDropReps(ref, drop, steps)
          : timed
          ? cubit.stepDuration(ref, steps)
          : cubit.stepReps(ref, steps);
    }
    return ColoredBox(
      color: ForgeStyle.of(context).colors.surfaceBar,
      child: SafeArea(
        top: false,
        child: StepBar(
          step: step,
          onStep: onStep,
          atLeast: now <= least,
          atMost: now >= most,
          other: !type.logsWeight
              ? null
              : StepBarOther(
                  label: typed.count
                      ? l10n.weightUnitLabel(unit)
                      : timed
                      ? l10n.workoutColumnSeconds
                      : l10n.workoutColumnReps,
                  back: typed.count,
                  onPressed: () =>
                      typing.start((set: ref, drop: drop, count: !typed.count)),
                ),
          rest: rest.phase == RestPhase.running
              ? StepBarRest(time: _time(l10n, rest), progress: rest.progress)
              : null,
          logLabel: set.done ? l10n.setPanelDone : l10n.workoutLogShort,
          onLog: () =>
              set.done ? _corrected(ref) : logSet(context, typing, ref),
        ),
      ),
    );
  }

  /// A done set was put right: back to the set to do it was picked from.
  void _corrected(SetRef ref) {
    typing.stop();
    final workout = state.workout!;
    final left = this.left;
    final next =
        left != null && !workout.exercises[left.exercise].sets[left.set].done
        ? left
        : nextSet(workout, state.rest?.after ?? ref);
    if (next != null) cubit.selectSet(next);
  }
}

/// The running [stopwatch], which follows the [StopwatchCubit] by the
/// second.
class _Stopwatch extends StatelessWidget {
  const _Stopwatch({
    required this.stopwatch,
    required this.detail,
    required this.cubit,
    required this.typing,
  });

  final SetStopwatch stopwatch;
  final String detail;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<StopwatchCubit, StopwatchState>(
      builder: (context, timing) {
        final paused = timing.phase == StopwatchPhase.paused;
        final goal = stopwatch.goalS;
        return StopwatchBar(
          time: l10n.elapsedText(Duration(seconds: timing.seconds)),
          status: switch (timing.phase) {
            StopwatchPhase.paused => l10n.stopwatchPaused,
            StopwatchPhase.leadIn =>
              timing.side == StopwatchSide.left
                  ? l10n.stopwatchSwitchSides
                  : l10n.stopwatchGetReady,
            _ =>
              timing.unilateral
                  ? l10n.stopwatchSideText(timing.side)
                  : l10n.stopwatchRunning,
          },
          detail: detail,
          progress: goal == null || goal <= 0
              ? null
              : timing.phase == StopwatchPhase.leadIn ||
                    paused && stopwatch.frozen.isNegative
              ? 0
              : (timing.seconds / goal).clamp(0, 1).toDouble(),
          paused: paused,
          pauseLabel: paused ? l10n.stopwatchResume : l10n.stopwatchPause,
          onPause: paused ? cubit.resumeStopwatch : cubit.pauseStopwatch,
          stopLabel: l10n.stopwatchStop,
          onStop: () => _stop(context, stopwatch.set),
        );
      },
    );
  }

  /// A set that could not be logged for its weight opens the keyboard there.
  void _stop(BuildContext context, SetRef ref) {
    final pause = TapPause.of(context);
    cubit.stopStopwatch();
    final state = cubit.state;
    if (state.stopwatch != null || !cubit.hasSet(ref)) return;
    if (state.workout!.exercises[ref.exercise].sets[ref.set].done) {
      pause.start();
    } else if (state.invalidSet == ref) {
      if (refusedValues(state, ref).firstOrNull case final refused?) {
        typing.start(refused);
      }
    }
  }
}
