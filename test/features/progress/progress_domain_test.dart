import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/progress/domain/body_snapshot.dart';
import 'package:get_workout/features/progress/domain/progress_usecases.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

void main() {
  group('strengthHighlight', () {
    final now = DateTime(2026, 11, 13, 12);
    ExerciseStats stats(List<(DateTime, double?)> points) => ExerciseStats(
      history: [
        for (final (date, kg) in points)
          HistoryPoint(date: date, workoutId: 'w', bestE1rmKg: kg),
      ],
    );

    test('the most recently trained with an e1RM, its latest', () {
      final highlight = strengthHighlight({
        'squat': stats([(DateTime(2026, 11, 1), 120)]),
        // The latest workout's best, not the all-time best.
        'bench': stats([
          (DateTime(2026, 10, 30), 104),
          (DateTime(2026, 11, 10), 100),
        ]),
        // No e1RM, e.g. a plank: left out though the newest.
        'plank': stats([(DateTime(2026, 11, 12), null)]),
      }, now: now);

      expect(highlight?.exerciseId, 'bench');
      expect(highlight?.e1rmKg, 100);
    });

    test('changes since the first e1RM of the last 2 weeks', () {
      final highlight = strengthHighlight({
        'bench': stats([
          // Before the 2 weeks, from midnight of October 30: not the start.
          (DateTime(2026, 10, 29, 23), 90),
          (DateTime(2026, 10, 30), 101),
          (DateTime(2026, 11, 13), 104),
        ]),
      }, now: now);

      expect(highlight?.change, (kg: 3.0, weeks: 2));
      expect(highlight?.trend, [101, 104]);
    });

    test('one e1RM in the 2 weeks has no change', () {
      final highlight = strengthHighlight({
        'bench': stats([
          (DateTime(2026, 8, 1), 90),
          (DateTime(2026, 11, 10), 100),
        ]),
      }, now: now);
      expect(highlight?.change, isNull);

      final old = strengthHighlight({
        'bench': stats([
          (DateTime(2026, 6, 1), 90),
          (DateTime(2026, 7, 1), 95),
        ]),
      }, now: now);
      expect(old?.change, isNull);
      expect(old?.trend, isEmpty);
    });

    test('ties go by id; none without stats', () {
      final day = DateTime(2026, 11, 10);
      final highlight = strengthHighlight({
        'b': stats([(day, 1)]),
        'a': stats([(day, 2)]),
      }, now: now);
      expect(highlight?.exerciseId, 'a');
      expect(strengthHighlight(const {}, now: now), isNull);
    });
  });

  test('WatchStrengthHighlights reads the user\'s stats', () async {
    final repository = MockWorkoutRepository();
    when(() => repository.watchAllStats('u1')).thenAnswer(
      (_) => Stream.value({
        'squat': ExerciseStats(
          history: [
            HistoryPoint(
              date: DateTime(2026, 11, 1),
              workoutId: 'w',
              bestE1rmKg: 100,
            ),
          ],
        ),
      }),
    );

    final highlights = await WatchStrengthHighlights(
      repository,
      clock: () => DateTime(2026, 11, 13),
    )('u1').first;
    expect(
      highlights.latest,
      const StrengthHighlight(exerciseId: 'squat', e1rmKg: 100, trend: [100]),
    );
    expect(highlights.of('squat'), highlights.latest);
    expect(highlights.of('bench'), isNull);
    expect(highlights.trained, isTrue);
  });

  group('strengthCandidates', () {
    final now = DateTime(2026, 11, 13, 12);
    ExerciseStats stats(List<(DateTime, double?)> points) => ExerciseStats(
      history: [
        for (final (date, kg) in points)
          HistoryPoint(date: date, workoutId: 'w', bestE1rmKg: kg),
      ],
    );

    test('e1RM exercises trained in the last 8 weeks, with their sessions', () {
      final candidates = strengthCandidates({
        // Midnight of September 18 is the first moment of the 8 weeks.
        'squat': stats([
          (DateTime(2026, 9, 17, 23), 100),
          (DateTime(2026, 9, 18), 105),
          (DateTime(2026, 11, 2), 110),
        ]),
        'bench': stats([(DateTime(2026, 11, 10), 90)]),
        // Last trained before the 8 weeks, no e1RM at all.
        'old': stats([(DateTime(2026, 9, 17), 80)]),
        'plank': stats([(DateTime(2026, 11, 12), null)]),
      }, now: now);

      expect(
        {for (final c in candidates) c.exerciseId: (c.sessions, c.last)},
        {
          'squat': (2, DateTime(2026, 11, 2)),
          'bench': (1, DateTime(2026, 11, 10)),
        },
      );
    });

    test('none for no stats', () {
      expect(strengthCandidates(const {}, now: now), isEmpty);
    });
  });

  group('strengthCandidatesByPopularity', () {
    StrengthCandidate candidate(String id, int day) => StrengthCandidate(
      exerciseId: id,
      sessions: 1,
      last: DateTime(2026, 11, day),
    );
    final popularity = {'squat': 2, 'bench': 1, 'curl': 40, 'row': 40};

    test('the lowest popularity first, custom after the catalogue', () {
      final sorted = strengthCandidatesByPopularity([
        candidate('custom_mine', 12),
        candidate('curl', 3),
        candidate('squat', 1),
        candidate('bench', 2),
      ], popularityOf: (id) => popularity[id]);
      expect(
        [for (final c in sorted) c.exerciseId],
        ['bench', 'squat', 'curl', 'custom_mine'],
      );
    });

    test('equal popularity goes to the one trained last, then by id', () {
      final sorted = strengthCandidatesByPopularity([
        candidate('row', 5),
        candidate('curl', 5),
        candidate('lat', 9),
      ], popularityOf: (id) => id == 'lat' ? 40 : popularity[id]);
      expect([for (final c in sorted) c.exerciseId], ['lat', 'curl', 'row']);
    });
  });

  group('bodySnapshot', () {
    final now = DateTime(2026, 11, 13, 12);
    BodyEntry entry(String id, DateTime date, {double? kg}) => BodyEntry(
      id: id,
      date: date,
      weightKg: kg,
      measurements: kg == null ? const {BodyMeasurement.waist: 80} : const {},
    );

    test('the latest weight, 2 weeks of them and the newest body fat', () {
      // Newest first, as the list holds them.
      final entries = [
        entry('e4', DateTime(2026, 11, 12), kg: 80),
        entry('e3', DateTime(2026, 11, 3)),
        entry('e2', DateTime(2026, 10, 31), kg: 82),
        entry('e1', DateTime(2026, 10, 1), kg: 85),
      ];

      final snapshot = bodySnapshot(entries, const {
        'e3': 18.5,
        'e1': 20,
      }, now: now);

      expect(snapshot.latest, (date: DateTime(2026, 11, 12), kg: 80.0));
      // Over the 2 weeks' weights, not since the weigh-in before.
      expect(snapshot.change, (kg: -2.0, weeks: 2));
      // 1 October is more than 2 weeks back.
      expect(snapshot.weights, [
        (date: DateTime(2026, 10, 31), kg: 82.0),
        (date: DateTime(2026, 11, 12), kg: 80.0),
      ]);
      expect(snapshot.latestBodyFat, (
        date: DateTime(2026, 11, 3),
        percent: 18.5,
      ));
    });

    test('a single weigh-in has no change', () {
      final snapshot = bodySnapshot(
        [entry('e1', DateTime(2026, 11, 12), kg: 80)],
        const {},
        now: now,
      );
      expect(snapshot.change, isNull);
    });

    test('nothing logged shows nothing', () {
      expect(bodySnapshot(const [], const {}, now: now), const BodySnapshot());
    });
  });
}
