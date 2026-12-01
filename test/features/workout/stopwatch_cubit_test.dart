import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/stopwatch_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _WorkoutCubit extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

void main() {
  final start = DateTime(2026, 12, 1, 9);
  const ref = (exercise: 0, set: 0);

  late _WorkoutCubit workout;
  late StreamController<ActiveWorkoutState> states;
  late ActiveWorkoutState state;

  /// Time that passed with the app suspended, so no timer ran.
  var skew = Duration.zero;

  setUp(() {
    workout = _WorkoutCubit();
    states = StreamController.broadcast(sync: true);
    state = const ActiveWorkoutState();
    when(() => workout.state).thenAnswer((_) => state);
    when(() => workout.stream).thenAnswer((_) => states.stream);
  });

  tearDown(() => states.close());

  void emit(SetStopwatch? stopwatch) {
    state = ActiveWorkoutState(stopwatch: stopwatch);
    states.add(state);
  }

  /// Runs [body] with a cubit on a fake clock starting at [start].
  void run(
    void Function(FakeAsync async, StopwatchCubit cubit) body, {
    SetStopwatch? before,
  }) => fakeAsync((async) {
    state = ActiveWorkoutState(stopwatch: before);
    skew = Duration.zero;
    final cubit = StopwatchCubit(
      workout: workout,
      clock: () => async.getClock(start).now().add(skew),
    );
    body(async, cubit);
    unawaited(cubit.close());
    async.flushMicrotasks();
  });

  StopwatchState showing(
    StopwatchPhase phase,
    int seconds, {
    StopwatchSide side = StopwatchSide.right,
    bool unilateral = false,
    int signals = 0,
  }) => StopwatchState(
    phase: phase,
    side: side,
    unilateral: unilateral,
    seconds: seconds,
    goalSignals: signals,
  );

  test('shows nothing without a stopwatch', () {
    run((async, cubit) => expect(cubit.state, const StopwatchState()));
  });

  test('counts the wait down, then the time up, by the second', () {
    run((async, cubit) {
      emit(SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start));
      expect(cubit.state, showing(StopwatchPhase.leadIn, 3));
      async.elapse(const Duration(milliseconds: 1100));
      expect(cubit.state, showing(StopwatchPhase.leadIn, 2));
      async.elapse(const Duration(seconds: 2));
      expect(cubit.state, showing(StopwatchPhase.running, 0));
      async.elapse(const Duration(seconds: 38));
      expect(cubit.state, showing(StopwatchPhase.running, 38));
    });
  });

  test('stands still while paused and goes on from there', () {
    final watch = SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start);
    run((async, cubit) {
      emit(watch);
      async.elapse(const Duration(seconds: 13));
      final paused = watch.pause(start.add(const Duration(seconds: 13)));
      emit(paused);
      expect(cubit.state, showing(StopwatchPhase.paused, 10));
      async.elapse(const Duration(seconds: 30));
      expect(cubit.state, showing(StopwatchPhase.paused, 10));

      emit(paused.resume(start.add(const Duration(seconds: 43))));
      async.elapse(const Duration(seconds: 5));
      expect(cubit.state, showing(StopwatchPhase.running, 15));
    });
  });

  test('a pause in the wait shows what is left of it', () {
    final watch = SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start);
    run((async, cubit) {
      emit(watch.pause(start.add(const Duration(seconds: 1))));
      expect(cubit.state, showing(StopwatchPhase.paused, 2));
    });
  });

  test('says which side of a one-sided exercise it is on', () {
    final watch = SetStopwatch(
      exerciseId: 'plank',
      set: ref,
      begunAt: start,
      unilateral: true,
    );
    run((async, cubit) {
      emit(watch);
      async.elapse(const Duration(seconds: 23));
      expect(
        cubit.state,
        showing(StopwatchPhase.running, 20, unilateral: true),
      );
      emit(watch.stop(start.add(const Duration(seconds: 23))).next);
      expect(
        cubit.state,
        showing(
          StopwatchPhase.leadIn,
          5,
          unilateral: true,
          side: StopwatchSide.left,
        ),
      );
    });
  });

  test('is gone with the stopwatch', () {
    run((async, cubit) {
      emit(SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start));
      emit(null);
      expect(cubit.state.phase, isNull);
      async.elapse(const Duration(seconds: 10));
      expect(cubit.state.phase, isNull);
    });
  });

  group('the goal', () {
    final watch = SetStopwatch(
      exerciseId: 'plank',
      set: ref,
      begunAt: start,
      goalS: 10,
    );

    test('is signalled once, as the count reaches it, and counting goes '
        'on', () {
      run((async, cubit) {
        emit(watch);
        async.elapse(const Duration(seconds: 12));
        expect(cubit.state.goalSignals, 0);
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state, showing(StopwatchPhase.running, 10, signals: 1));
        async.elapse(const Duration(seconds: 20));
        expect(cubit.state, showing(StopwatchPhase.running, 30, signals: 1));
      });
    });

    test('not again after a pause', () {
      run((async, cubit) {
        emit(watch);
        async.elapse(const Duration(seconds: 15));
        final now = start.add(const Duration(seconds: 15));
        emit(watch.pause(now));
        emit(watch.pause(now).resume(now.add(const Duration(seconds: 5))));
        async.elapse(const Duration(seconds: 10));
        expect(cubit.state.goalSignals, 1);
      });
    });

    test('is signalled on each side of a one-sided exercise', () {
      final both = SetStopwatch(
        exerciseId: 'plank',
        set: ref,
        begunAt: start,
        unilateral: true,
        goalS: 10,
      );
      run((async, cubit) {
        emit(both);
        async.elapse(const Duration(seconds: 14));
        expect(cubit.state.goalSignals, 1);
        emit(both.stop(start.add(const Duration(seconds: 14))).next);
        async.elapse(const Duration(seconds: 5 + 11));
        expect(cubit.state.goalSignals, 2);
      });
    });

    test('is not signalled by a stopwatch already past it at start', () {
      run(
        (async, cubit) {
          async.elapse(const Duration(seconds: 100));
          expect(cubit.state.goalSignals, 0);
        },
        before: SetStopwatch(
          exerciseId: 'plank',
          set: ref,
          begunAt: start.subtract(const Duration(seconds: 60)),
          goalS: 10,
        ),
      );
    });

    test('not when it was reached while the app was away, once it is back', () {
      run((async, cubit) {
        emit(watch);
        async.elapse(const Duration(seconds: 5));
        // Suspended: the timers did not run, then the app shows again.
        skew = const Duration(seconds: 60);
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state, showing(StopwatchPhase.running, 63, signals: 0));
        async.elapse(const Duration(seconds: 30));
        expect(cubit.state.goalSignals, 0);
      });
    });

    test('never without one', () {
      run((async, cubit) {
        emit(SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start));
        async.elapse(const Duration(minutes: 5));
        expect(cubit.state.goalSignals, 0);
      });
    });
  });
}
