import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';

import '../domain/set_stopwatch.dart';
import 'active_workout_cubit.dart';

class StopwatchState extends Equatable {
  const StopwatchState({
    this.phase,
    this.side = StopwatchSide.right,
    this.unilateral = false,
    this.seconds = 0,
    this.goalSignals = 0,
  });

  /// Null with no stopwatch.
  final StopwatchPhase? phase;
  final StopwatchSide side;
  final bool unilateral;

  /// Whole seconds left of the wait, rounded up, in [StopwatchPhase.leadIn];
  /// otherwise the seconds counted.
  final int seconds;

  /// How often the goal was reached; each rise is a signal to give.
  final int goalSignals;

  StopwatchState copyWith({
    StopwatchPhase? Function()? phase,
    StopwatchSide? side,
    bool? unilateral,
    int? seconds,
    int? goalSignals,
  }) => StopwatchState(
    phase: phase != null ? phase() : this.phase,
    side: side ?? this.side,
    unilateral: unilateral ?? this.unilateral,
    seconds: seconds ?? this.seconds,
    goalSignals: goalSignals ?? this.goalSignals,
  );

  @override
  List<Object?> get props => [phase, side, unilateral, seconds, goalSignals];
}

/// Follows the stopwatch of the workout in progress from its times on the
/// device clock, and emits only that, so nothing else rebuilds every
/// second. Reaching the goal of a side is signalled once (a rise of
/// [StopwatchState.goalSignals]); the stopwatch goes on counting, and one
/// already past its goal when the app starts anew signals nothing.
class StopwatchCubit extends Cubit<StopwatchState> {
  StopwatchCubit({
    required ActiveWorkoutCubit workout,
    DateTime Function()? clock,
  }) : _workout = workout,
       _clock = clock ?? DateTime.now,
       super(const StopwatchState()) {
    _follow(workout.state.stopwatch);
    _subscription = workout.stream
        .map((state) => state.stopwatch)
        .distinct()
        .listen(_follow);
  }

  /// A goal reached longer ago than this, e.g. while the app was in the
  /// background, is not signalled.
  static const overLate = Duration(seconds: 2);

  final ActiveWorkoutCubit _workout;
  final DateTime Function() _clock;
  late final StreamSubscription<SetStopwatch?> _subscription;
  Timer? _timer;

  /// The side whose goal was signalled or passed already.
  (DateTime, StopwatchSide)? _signalled;
  (DateTime, StopwatchSide)? _side;

  void _follow(SetStopwatch? stopwatch) {
    _timer?.cancel();
    if (stopwatch == null) {
      _side = _signalled = null;
      emit(state.copyWith(phase: () => null, seconds: 0));
      return;
    }
    final now = _clock();
    final side = (stopwatch.begunAt, stopwatch.side);
    if (_side != side) {
      _side = side;
      final goal = stopwatch.goalS;
      _signalled = goal != null && stopwatch.elapsed(now) >= _goal(goal)
          ? side
          : null;
    }
    _tick(stopwatch);
  }

  static Duration _goal(int seconds) => Duration(seconds: seconds);

  void _tick([SetStopwatch? current]) {
    final stopwatch = current ?? _workout.state.stopwatch;
    if (stopwatch == null) return;
    final now = _clock();
    final phase = stopwatch.phaseAt(now);
    var signals = state.goalSignals;
    final goal = stopwatch.goalS;
    if (phase == StopwatchPhase.running &&
        goal != null &&
        _signalled != _side &&
        stopwatch.elapsed(now) >= _goal(goal)) {
      _signalled = _side;
      // One reached while the app was away was the notification's to tell.
      if (stopwatch.elapsed(now) - _goal(goal) <= overLate) signals++;
    }
    final Duration shown;
    final Duration untilChange;
    switch (phase) {
      case StopwatchPhase.leadIn:
        final left = stopwatch.waitLeft(now);
        final seconds = (left.inMicroseconds / Duration.microsecondsPerSecond)
            .ceil();
        shown = Duration(seconds: seconds);
        untilChange = left - Duration(seconds: seconds - 1);
      case StopwatchPhase.running:
        final elapsed = stopwatch.elapsed(now);
        shown = Duration(seconds: elapsed.inSeconds);
        untilChange =
            const Duration(seconds: 1) -
            Duration(microseconds: elapsed.inMicroseconds % 1000000);
      case StopwatchPhase.paused:
        final frozen = stopwatch.frozen;
        shown = frozen.isNegative
            ? Duration(
                seconds:
                    (-frozen.inMicroseconds / Duration.microsecondsPerSecond)
                        .ceil(),
              )
            : Duration(seconds: frozen.inSeconds);
        untilChange = Duration.zero;
    }
    emit(
      StopwatchState(
        phase: phase,
        side: stopwatch.side,
        unilateral: stopwatch.unilateral,
        seconds: shown.inSeconds,
        goalSignals: signals,
      ),
    );
    if (phase != StopwatchPhase.paused) {
      _timer = Timer(untilChange, _tick);
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _subscription.cancel();
    return super.close();
  }
}
