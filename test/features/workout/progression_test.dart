import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/progression.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

import 'fixtures.dart';

void main() {
  group('the best set', () {
    test('is the heaviest, then the one with most reps', () {
      final best = bestSet([
        lift(100, 3, type: SetType.warmup),
        lift(80, 8),
        lift(82.5, 5),
        lift(82.5, 6),
      ], LoggingType.weightReps);
      expect(best, lift(82.5, 6));
    });

    test('is the least assistance for an assisted exercise', () {
      final best = bestSet([
        lift(30, 8),
        lift(20, 6),
      ], LoggingType.assistedBodyweight);
      expect(best, lift(20, 6));
    });

    test('is the longest of timed sets', () {
      final best = bestSet(const [
        WorkoutSet(durationS: 40),
        WorkoutSet(durationS: 45),
      ], LoggingType.duration);
      expect(best?.durationS, 45);
    });

    test('is none without a working set', () {
      expect(
        bestSet([lift(40, 8, type: SetType.warmup)], LoggingType.weightReps),
        isNull,
      );
    });
  });

  group('the target', () {
    LastSession last(List<WorkoutSet> sets) =>
        LastSession(date: DateTime(2026, 11, 6), workoutId: 'w3', sets: sets);

    HistoryPoint point(String id, int day, double kg, int reps) => HistoryPoint(
      date: DateTime(2026, 11, day),
      workoutId: id,
      bestSet: (weightKg: kg, reps: reps, durationS: null),
    );

    /// Squat 6-8 unless said otherwise.
    ProgressionTarget? target(
      List<WorkoutSet> sets, {
      List<HistoryPoint> history = const [],
      LoggingType type = LoggingType.weightReps,
      int? repMin = 6,
      int? repMax = 8,
      double step = 2.5,
    }) => progressionTarget(
      type: type,
      stats: ExerciseStats(last: last(sets), history: history),
      stepKg: step,
      repMin: repMin,
      repMax: repMax,
    );

    List<double?> weights(ProgressionTarget? target) => [
      for (final set in target!.sets) set.weightKg,
    ];
    List<int?> reps(ProgressionTarget? target) => [
      for (final set in target!.sets) set.reps,
    ];

    test('is none without a last workout or a working set', () {
      expect(
        progressionTarget(
          type: LoggingType.weightReps,
          stats: null,
          stepKg: 2.5,
        ),
        isNull,
      );
      expect(
        progressionTarget(
          type: LoggingType.weightReps,
          stats: const ExerciseStats(),
          stepKg: 2.5,
        ),
        isNull,
      );
      expect(target([lift(40, 8, type: SetType.warmup)]), isNull);
    });

    test('goes one step up with reps back at the bottom at the top', () {
      final result = target([lift(80, 8), lift(80, 8), lift(77.5, 9)]);
      expect(result!.reason, ProgressionReason.stepUp);
      expect(weights(result), [82.5, 82.5, 80]);
      expect(reps(result), [6, 6, 6]);
      expect(result.weightKg, 82.5);
      expect(result.reps, (low: 6, high: 8));
      expect(result.topReps, 8);
      expect(result.setsDone, 3);
    });

    test('adds a rep to the sets below the top, same weight', () {
      final result = target([lift(80, 8), lift(80, 7), lift(80, 6)]);
      expect(result!.reason, ProgressionReason.addRep);
      expect(weights(result), [80, 80, 80]);
      expect(reps(result), [8, 8, 7]);
      expect(result.reps, (low: 7, high: 8));
    });

    test('repeats it when the top was reached at Max effort', () {
      final result = target([lift(80, 8), lift(80, 8).copyWith(rir: () => 0)]);
      expect(result!.reason, ProgressionReason.heldAtLimit);
      expect(weights(result), [80, 80]);
      expect(reps(result), [8, 8]);
    });

    test('repeats it when the top was reached but Failed', () {
      final result = target([
        lift(80, 8),
        lift(80, 8).copyWith(toFailure: true, rir: () => 0),
      ]);
      expect(result!.reason, ProgressionReason.heldAtLimit);
    });

    test('Hard effort still goes up', () {
      final result = target([lift(80, 8).copyWith(rir: () => 1)]);
      expect(result!.reason, ProgressionReason.stepUp);
    });

    test('holds after two workouts in a row below the range', () {
      final result = target(
        [lift(80, 5), lift(80, 4)],
        history: [point('w2', 4, 80, 5), point('w3', 6, 80, 5)],
      );
      expect(result!.reason, ProgressionReason.hold);
      expect(weights(result), [80, 80]);
      expect(reps(result), [5, 4]);
    });

    test('holds after a Failed one then one below the range', () {
      final result = target(
        [lift(80, 7).copyWith(toFailure: true, rir: () => 0)],
        history: [point('w2', 4, 80, 5), point('w3', 6, 80, 7)],
      );
      expect(result!.reason, ProgressionReason.hold);
    });

    test('takes 10 % off, rounded to the step, the third time', () {
      final result = target(
        [lift(80, 5), lift(60, 5)],
        history: [
          point('w1', 2, 80, 4),
          point('w2', 4, 80, 5),
          point('w3', 6, 80, 5),
        ],
      );
      expect(result!.reason, ProgressionReason.deload);
      expect(weights(result), [72.5, 55]);
      expect(reps(result), [6, 6]);
    });

    test('a deload is always lighter, also for a small load', () {
      final result = target(
        [lift(5, 5)],
        history: [
          point('w1', 2, 5, 4),
          point('w2', 4, 5, 5),
          point('w3', 6, 5, 5),
        ],
      );
      expect(weights(result), [2.5]);
    });

    test('a miss at another weight does not count', () {
      final result = target(
        [lift(80, 5)],
        history: [point('w2', 4, 77.5, 5), point('w3', 6, 80, 5)],
      );
      expect(result!.reason, ProgressionReason.addRep);
    });

    test('a workout in range ends the run', () {
      final result = target(
        [lift(80, 5)],
        history: [
          point('w1', 2, 80, 4),
          point('w2', 4, 80, 7),
          point('w3', 6, 80, 5),
        ],
      );
      expect(result!.reason, ProgressionReason.addRep);
    });

    test('history without a best set counts as no miss', () {
      final result = target(
        [lift(80, 5)],
        history: [
          HistoryPoint(date: DateTime(2026, 11, 4), workoutId: 'w2'),
          point('w3', 6, 80, 5),
        ],
      );
      expect(result!.reason, ProgressionReason.addRep);
    });

    test('with no range is last time\'s', () {
      final result = target(
        [lift(80, 9), lift(80, 7)],
        repMin: null,
        repMax: null,
      );
      expect(result!.reason, ProgressionReason.repeatLast);
      expect(weights(result), [80, 80]);
      expect(reps(result), [9, 7]);
    });

    test('adds 5 s to timed sets', () {
      final result = target(
        const [WorkoutSet(durationS: 40), WorkoutSet(durationS: 35)],
        type: LoggingType.duration,
        repMin: null,
        repMax: null,
      );
      expect(result!.reason, ProgressionReason.addTime);
      expect([for (final s in result.sets) s.durationS], [45, 40]);
      expect(result.durationS, 45);
      expect(result.reps, isNull);
    });

    test('keeps the weight of a weighted timed set', () {
      final result = target(
        const [WorkoutSet(weightKg: 20, durationS: 30)],
        type: LoggingType.weightDuration,
        repMin: null,
        repMax: null,
      );
      expect(result!.sets.single, (weightKg: 20.0, reps: null, durationS: 35));
    });

    test('adds a rep to bodyweight reps, whatever the range', () {
      final result = target(const [
        WorkoutSet(reps: 12),
        WorkoutSet(reps: 10),
      ], type: LoggingType.reps);
      expect(result!.reason, ProgressionReason.addBodyweightRep);
      expect(reps(result), [13, 11]);
    });

    test('treats a weighted bodyweight exercise with no added weight so', () {
      final result = target(const [
        WorkoutSet(reps: 8),
      ], type: LoggingType.weightedBodyweight);
      expect(result!.reason, ProgressionReason.addBodyweightRep);
    });

    test('steps up the added weight of a weighted bodyweight exercise', () {
      final result = target([
        lift(10, 8),
      ], type: LoggingType.weightedBodyweight);
      expect(result!.reason, ProgressionReason.stepUp);
      expect(weights(result), [12.5]);
    });

    test('leaves a drop set as it was', () {
      final result = target([lift(80, 8), lift(60, 15, type: SetType.drop)]);
      expect(result!.reason, ProgressionReason.stepUp);
      expect(weights(result), [82.5, 60]);
      expect(reps(result), [6, 15]);
    });
  });
}
