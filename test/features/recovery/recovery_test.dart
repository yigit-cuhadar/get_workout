import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/recovery/domain/recovery.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

void main() {
  final now = DateTime(2026, 11, 11, 12);

  WorkoutSet working({
    int? rir,
    bool toFailure = false,
    SetType type = SetType.normal,
    bool done = true,
    List<Drop> drops = const [],
  }) => WorkoutSet(
    type: type,
    weightKg: 50,
    reps: 8,
    rir: rir,
    toFailure: toFailure,
    done: done,
    drops: drops,
  );

  /// A workout finished [hoursAgo] before now with one exercise.
  Workout done(
    List<WorkoutSet> sets, {
    double hoursAgo = 0,
    List<Muscle> main = const [Muscle.pec],
    List<Muscle> secondary = const [],
  }) => Workout(
    id: 'w$hoursAgo',
    startedAt: now.subtract(const Duration(hours: 5)),
    finishedAt: now.subtract(Duration(minutes: (hoursAgo * 60).round())),
    name: 'Workout',
    exercises: [
      WorkoutExercise(
        exerciseId: 'e',
        name: 'e',
        loggingType: LoggingType.weightReps,
        mainMuscles: main,
        secondaryMuscles: secondary,
        sets: sets,
      ),
    ],
  );

  double fatigue(Recovery r, Muscle m) => r.of(m).fatigue;

  test('every one of the 18 muscles is listed, untrained ones ready', () {
    final recovery = recoveryOf(const [], now: now);

    expect(recovery.muscles, hasLength(18));
    expect(recovery.muscles.map((r) => r.muscle), Muscle.values);
    expect(recovery.muscles.every((r) => r.fatigue == 0), isTrue);
    expect(recovery.muscles.every((r) => r.readyIn == Duration.zero), isTrue);
    expect(recovery.mostFatigued, isNull);
    expect(recovery.notReady, isEmpty);
  });

  test('a set adds 1 to each main and 0.5 to each secondary muscle', () {
    final recovery = recoveryOf([
      done(
        [working(), working()],
        main: [Muscle.pec, Muscle.lat],
        secondary: [Muscle.triceps],
      ),
    ], now: now);

    expect(fatigue(recovery, Muscle.pec), 2);
    expect(fatigue(recovery, Muscle.lat), 2);
    expect(fatigue(recovery, Muscle.triceps), 1);
    expect(fatigue(recovery, Muscle.biceps), 0);
  });

  test('Max and Failed effort count 1.2, Easy 0.7, the rest 1', () {
    double one(WorkoutSet set) => fatigue(
      recoveryOf([
        done([set]),
      ], now: now),
      Muscle.pec,
    );

    expect(one(working(rir: 0)), 1.2);
    expect(one(working(toFailure: true)), 1.2);
    expect(one(working(toFailure: true, rir: 4)), 1.2);
    expect(one(working(rir: 4)), 0.7);
    expect(one(working(rir: 5)), 0.7);
    expect(one(working(rir: 3)), 1);
    expect(one(working(rir: 1)), 1);
    expect(one(working()), 1);
  });

  test('warm-ups and undone sets never count; a drop set is one set', () {
    final recovery = recoveryOf([
      done([
        working(type: SetType.warmup),
        working(done: false),
        working(type: SetType.drop, drops: const [Drop(), Drop()]),
      ]),
    ], now: now);

    expect(fatigue(recovery, Muscle.pec), 1);
  });

  test('a muscle in both lists counts as main and as secondary', () {
    final recovery = recoveryOf([
      done([working()], main: [Muscle.pec], secondary: [Muscle.pec]),
    ], now: now);

    expect(fatigue(recovery, Muscle.pec), 1.5);
  });

  group('fading', () {
    double after(Muscle muscle, double hoursAgo) => fatigue(
      recoveryOf([
        done(
          [working(), working(), working(), working()],
          main: [muscle],
          hoursAgo: hoursAgo,
        ),
      ], now: now),
      muscle,
    );

    test('large muscles fade linearly to 0 over 72 h', () {
      for (final muscle in RecoveryRules.largeMuscles) {
        expect(after(muscle, 0), 4);
        expect(after(muscle, 18), closeTo(3, 1e-9));
        expect(after(muscle, 36), closeTo(2, 1e-9));
        expect(after(muscle, 71), closeTo(4 / 72, 1e-9));
        expect(after(muscle, 72), 0);
        expect(after(muscle, 100), 0);
      }
    });

    test('the rest fade over 48 h', () {
      expect(RecoveryRules.largeMuscles, hasLength(5));
      for (final muscle in Muscle.values.where(
        (m) => !RecoveryRules.largeMuscles.contains(m),
      )) {
        expect(after(muscle, 12), closeTo(3, 1e-9));
        expect(after(muscle, 24), closeTo(2, 1e-9));
        expect(after(muscle, 48), 0);
        expect(after(muscle, 60), 0);
      }
    });

    test('contributions of different workouts add up', () {
      final recovery = recoveryOf([
        done([working(), working()], hoursAgo: 36),
        done([working(), working()], hoursAgo: 0),
      ], now: now);

      expect(fatigue(recovery, Muscle.pec), closeTo(3, 1e-9));
    });

    test('a workout still running counts at now, and so does one from a '
        'clock running ahead', () {
      final running = Workout(
        id: 'r',
        startedAt: now.subtract(const Duration(hours: 1)),
        name: 'Running',
        exercises: done([working(), working()]).exercises,
      );
      final ahead = done([working()], hoursAgo: -2);

      expect(fatigue(recoveryOf([running, ahead], now: now), Muscle.pec), 3);
    });
  });

  group('states', () {
    test('tired from 4, recovering from 1, else ready', () {
      expect(RecoveryRules.readinessOf(4), Readiness.tired);
      expect(RecoveryRules.readinessOf(3.99), Readiness.recovering);
      expect(RecoveryRules.readinessOf(1), Readiness.recovering);
      expect(RecoveryRules.readinessOf(0.99), Readiness.ready);
      expect(RecoveryRules.readinessOf(0), Readiness.ready);
    });

    test('the recovery reports each muscle\'s state', () {
      final recovery = recoveryOf([
        done(
          List.generate(4, (_) => working()),
          main: [Muscle.pec],
          secondary: [Muscle.triceps, Muscle.biceps],
        ),
        done([working()], main: [Muscle.calf], hoursAgo: 0),
      ], now: now);

      expect(recovery.of(Muscle.pec).readiness, Readiness.tired);
      expect(recovery.of(Muscle.triceps).readiness, Readiness.recovering);
      expect(recovery.of(Muscle.calf).readiness, Readiness.recovering);
      expect(recovery.of(Muscle.lat).readiness, Readiness.ready);
    });

    test('the most fatigued muscle leads; ties go in vocabulary order', () {
      final recovery = recoveryOf([
        done(
          [working(), working()],
          main: [Muscle.quads, Muscle.lat],
          secondary: [Muscle.calf],
        ),
        done([working(), working(), working()], main: [Muscle.pec]),
      ], now: now);

      expect(recovery.mostFatigued!.muscle, Muscle.pec);
      expect(recovery.notReady.map((r) => r.muscle), [
        Muscle.pec,
        Muscle.lat,
        Muscle.quads,
        Muscle.calf,
      ]);
    });
  });

  group('ready in', () {
    Duration readyIn(List<Workout> workouts, Muscle muscle) =>
        recoveryOf(workouts, now: now).of(muscle).readyIn;

    test('is when fatigue falls under 1', () {
      // 4 sets of a 72 h muscle now: 4 * (1 - t / 72) = 1 at t = 54 h.
      expect(
        readyIn([
          done(List.generate(4, (_) => working())),
        ], Muscle.pec).inMinutes,
        54 * 60,
      );
      // The same 36 h later: 2 * (1 - t / 72) = 1 at 36 h.
      expect(
        readyIn([
          done(List.generate(4, (_) => working()), hoursAgo: 36),
        ], Muscle.pec).inMinutes,
        18 * 60,
      );
      // A 48 h muscle: 2 sets, 1 = 2 * (1 - t / 48) at 24 h.
      expect(
        readyIn([
          done([working(), working()], main: [Muscle.biceps]),
        ], Muscle.biceps).inMinutes,
        24 * 60,
      );
    });

    test('adds the shares of two workouts', () {
      // Biceps: 1 set 40 h ago and 1 set now, before either fades out:
      // fatigue(t) = (1 - (40 + t) / 48) + (1 - t / 48) = 2 - (40 + 2t) / 48
      // = 1 at t = 4 h.
      expect(
        readyIn([
          done([working()], main: [Muscle.biceps], hoursAgo: 40),
          done([working()], main: [Muscle.biceps]),
        ], Muscle.biceps).inMinutes,
        4 * 60,
      );
    });

    test('crosses after a kink when the early share fades out above 1', () {
      // Quads (72 h): 3 sets now plus 3 sets 70 h ago, which fade out in
      // 2 h. Now: 3 + 3 * (2 / 72) = 3.0833; at 2 h: 3 * (70 / 72) =
      // 2.9167; 3 * (1 - t / 72) = 1 at t = 48 h.
      expect(
        readyIn([
          done(
            List.generate(3, (_) => working()),
            main: [Muscle.quads],
            hoursAgo: 70,
          ),
          done(List.generate(3, (_) => working()), main: [Muscle.quads]),
        ], Muscle.quads).inMinutes,
        48 * 60,
      );
    });

    test('is zero for a ready muscle, also one trained just now', () {
      expect(readyIn(const [], Muscle.pec), Duration.zero);
      expect(
        readyIn([
          done([working(rir: 4)]),
        ], Muscle.pec),
        Duration.zero,
      );
    });
  });
}
