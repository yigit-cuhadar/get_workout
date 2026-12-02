import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

import 'fixtures.dart';

void main() {
  final start = DateTime(2026, 12, 1, 9);
  DateTime after(int seconds) => start.add(Duration(seconds: seconds));
  const ref = (exercise: 0, set: 1);
  final watch = SetStopwatch(
    exerciseId: 'plank',
    set: ref,
    begunAt: start,
    goalS: 60,
  );
  final sides = SetStopwatch(
    exerciseId: 'plank',
    set: ref,
    begunAt: start,
    unilateral: true,
  );

  group('the wait before the count', () {
    test('lasts 3 s, then it counts from zero', () {
      expect(watch.phaseAt(after(0)), StopwatchPhase.leadIn);
      expect(watch.waitLeft(after(1)), const Duration(seconds: 2));
      expect(watch.elapsed(after(2)), Duration.zero);
      expect(watch.phaseAt(after(3)), StopwatchPhase.running);
      expect(watch.elapsed(after(3)), Duration.zero);
      expect(watch.elapsed(after(41)), const Duration(seconds: 38));
    });

    test('the system counts from where the wait ends', () {
      expect(watch.countsFrom, after(3));
    });

    test('stopping in it keeps nothing', () {
      expect(watch.stop(after(2)), (next: null, loggedS: null));
    });
  });

  group('pausing', () {
    test('freezes the time and resuming goes on from it', () {
      final paused = watch.pause(after(13));
      expect(paused.phaseAt(after(40)), StopwatchPhase.paused);
      expect(paused.elapsed(after(40)), const Duration(seconds: 10));
      expect(paused.frozen, const Duration(seconds: 10));

      final resumed = paused.resume(after(33));
      expect(resumed.phaseAt(after(33)), StopwatchPhase.running);
      expect(resumed.elapsed(after(38)), const Duration(seconds: 15));
      expect(resumed.countsFrom, after(23));
    });

    test('also freezes the wait, below zero', () {
      final paused = watch.pause(after(1));
      expect(paused.frozen, const Duration(seconds: -2));
      final resumed = paused.resume(after(11));
      expect(resumed.waitLeft(after(11)), const Duration(seconds: 2));
      expect(resumed.countsFrom, after(13));
    });

    test('pausing twice or resuming a running one changes nothing', () {
      final paused = watch.pause(after(13));
      expect(paused.pause(after(20)), paused);
      expect(watch.resume(after(20)), watch);
    });

    test('stopping while paused logs the time it stopped at', () {
      final stopped = watch.pause(after(13)).stop(after(100));
      expect(stopped.loggedS, 10);
    });
  });

  group('stopping', () {
    test('logs the whole seconds counted', () {
      expect(watch.stop(after(41)), (next: null, loggedS: 38));
      expect(
        watch.stop(start.add(const Duration(milliseconds: 41900))).loggedS,
        38,
      );
    });

    test('less than a second counted keeps nothing', () {
      expect(watch.stop(after(3)), (next: null, loggedS: null));
      expect(
        watch.stop(start.add(const Duration(milliseconds: 3900))).loggedS,
        isNull,
      );
    });

    test('never more than a set can hold', () {
      expect(watch.stop(after(200000)).loggedS, 86400);
    });
  });

  group('a one-sided exercise', () {
    test('goes from the right side to the left after a 5 s switch', () {
      final switching = sides.stop(after(23)).next!;
      expect(switching.side, StopwatchSide.left);
      expect(switching.rightS, 20);
      expect(switching.begunAt, after(23));
      expect(switching.phaseAt(after(27)), StopwatchPhase.leadIn);
      expect(switching.phaseAt(after(28)), StopwatchPhase.running);
      expect(switching.countsFrom, after(28));
      expect(sides.stop(after(23)).loggedS, isNull);
    });

    test('logs the shorter side', () {
      final switching = sides.stop(after(23)).next!;
      expect(switching.stop(after(28 + 15)), (next: null, loggedS: 15));
      expect(switching.stop(after(28 + 30)), (next: null, loggedS: 20));
    });

    test('stopping in the switch keeps the right side, logging nothing', () {
      final switching = sides.stop(after(23)).next!;
      expect(switching.stop(after(26)), (next: switching, loggedS: null));
      // Still there to log once the left side has counted.
      expect(switching.stop(after(28 + 15)).loggedS, 15);
    });

    test('stopping with the right side unstarted ends it', () {
      expect(sides.stop(after(3)), (next: null, loggedS: null));
    });

    test('keeps its goal on both sides', () {
      final both = SetStopwatch(
        exerciseId: 'plank',
        set: ref,
        begunAt: start,
        unilateral: true,
        goalS: 30,
      );
      expect(both.stop(after(40)).next!.goalS, 30);
    });
  });

  group('the goal', () {
    test('is reached when the count reaches it, not while paused', () {
      expect(watch.goalAt, after(63));
      expect(watch.pause(after(10)).goalAt, isNull);
      expect(
        SetStopwatch(exerciseId: 'plank', set: ref, begunAt: start).goalAt,
        isNull,
      );
    });

    test('moves with a pause', () {
      final resumed = watch.pause(after(13)).resume(after(23));
      expect(resumed.goalAt, after(73));
    });
  });

  group('a clock set back', () {
    test('shows the whole wait and no time counted', () {
      final back = start.subtract(const Duration(seconds: 30));
      expect(watch.phaseAt(back), StopwatchPhase.leadIn);
      expect(watch.waitLeft(back), stopwatchLeadIn);
      expect(watch.elapsed(back), Duration.zero);
      expect(watch.stop(back), (next: null, loggedS: null));
    });

    test('pausing before it began pauses at its start; a resume before '
        'the pause adds no time', () {
      final back = start.subtract(const Duration(seconds: 30));
      final paused = watch.pause(back);
      expect(paused.pausedAt, start);
      expect(paused.resume(back).pausedFor, Duration.zero);
    });
  });

  group('past the longest set', () {
    test('the time stops at what a set can hold, counting or paused', () {
      final long = after(3 + 90000);
      expect(watch.elapsed(long), const Duration(seconds: 86400));
      expect(watch.stop(long).loggedS, 86400);
      expect(watch.pause(long).frozen, const Duration(seconds: 86400));
    });
  });

  group('an edit', () {
    final plank = workout('w', [
      exercise('plank', [
        const WorkoutSet(durationS: 30, done: true),
        const WorkoutSet(),
      ], type: LoggingType.duration),
    ]);

    test('keeps it while its set is still to do', () {
      expect(watch.followEdit(plank, movesSets: false), watch);
    });

    test('ends it when its exercise is swapped or no longer timed', () {
      final swapped = workout('w', [
        exercise('side-plank', [
          const WorkoutSet(durationS: 30, done: true),
          const WorkoutSet(),
        ], type: LoggingType.duration),
      ]);
      expect(watch.followEdit(swapped, movesSets: false), isNull);
      final counted = workout('w', [
        exercise('plank', [const WorkoutSet(), const WorkoutSet()]),
      ]);
      expect(watch.followEdit(counted, movesSets: false), isNull);
    });

    test('ends it when sets move, or its set is done or gone', () {
      expect(watch.followEdit(plank, movesSets: true), isNull);
      final done = SetStopwatch(
        exerciseId: 'plank',
        set: (exercise: 0, set: 0),
        begunAt: start,
      );
      expect(done.followEdit(plank, movesSets: false), isNull);
      final gone = SetStopwatch(
        exerciseId: 'plank',
        set: (exercise: 3, set: 0),
        begunAt: start,
      );
      expect(gone.followEdit(plank, movesSets: false), isNull);
    });
  });
}
