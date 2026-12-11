import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/data/firestore_program_repository.dart';
import 'package:get_workout/features/exercises/domain/muscle_volume.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/domain/program_volume.dart';

import '../exercises/fixtures.dart';
import 'fixtures.dart';

void main() {
  test('counts every day once, main muscles fully and secondary by half', () {
    // Items a to d have 3 sets each.
    final volume = programVolume(program(id: 'p1'), {
      'a': exercise('a', main: [Muscle.pec], secondary: [Muscle.triceps]),
      'b': exercise('b', main: [Muscle.pec]),
      'c': exercise('c', main: [Muscle.quads], secondary: [Muscle.glute]),
      'd': exercise('d', main: [Muscle.hamstring]),
    });
    expect(volume.total, 12);
    expect(volume.sets, {
      Muscle.pec: 6,
      Muscle.triceps: 1.5,
      Muscle.quads: 3,
      Muscle.glute: 1.5,
      Muscle.hamstring: 3,
    });
  });

  test('keeps main and assisting sets apart, the counted ones unchanged', () {
    final volume = programVolume(program(id: 'p1'), {
      'a': exercise('a', main: [Muscle.pec], secondary: [Muscle.triceps]),
      'b': exercise('b', main: [Muscle.triceps], secondary: [Muscle.pec]),
      'c': exercise('c', main: [Muscle.quads]),
      'd': exercise('d', main: [Muscle.quads]),
    });
    expect(volume.splits, {
      Muscle.pec: const MuscleSets(main: 3, assisting: 3),
      Muscle.triceps: const MuscleSets(main: 3, assisting: 3),
      Muscle.quads: const MuscleSets(main: 6),
    });
    expect(volume.sets, {
      Muscle.pec: 4.5,
      Muscle.triceps: 4.5,
      Muscle.quads: 6,
    });
  });

  test('an exercise no longer in the library counts in the total only', () {
    final volume = programVolume(program(id: 'p1'), {
      'a': exercise('a', main: [Muscle.pec]),
    });
    expect(volume.total, 12);
    expect(volume.sets, {Muscle.pec: 3});
  });

  test('ranks every muscle, the busiest first, ties in vocabulary order', () {
    final volume = programVolume(program(id: 'p1'), {
      'a': exercise('a', main: [Muscle.quads]),
      'b': exercise('b', main: [Muscle.pec]),
      'c': exercise('c', main: [Muscle.quads]),
    });
    final ranked = volume.ranked;
    expect(ranked.length, Muscle.values.length);
    expect(ranked.take(2), [
      (muscle: Muscle.quads, sets: const MuscleSets(main: 6)),
      (muscle: Muscle.pec, sets: const MuscleSets(main: 3)),
    ]);
    // Untrained, in vocabulary order.
    expect(ranked[2], (muscle: Muscle.lat, sets: const MuscleSets()));
  });

  group('timesAWeek', () {
    test('a day on several weekdays counts each, one on none 0', () {
      expect(timesAWeek(const {1: 0, 3: 0, 5: 2}, 3), {0: 2, 1: 0, 2: 1});
    });

    test('a day index past the days counts as the day in turn', () {
      expect(timesAWeek(const {1: 0, 2: 1, 4: 2}, 2), {0: 2, 1: 1});
    });

    test('the legacy weekdays read as one day each in turn', () {
      final active = FirestoreProgramRepository.activeFromMap({
        'programId': 'p1',
        'weekdays': [1, 3, 5, 6],
        'nextDate': '2026-11-30',
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 2)),
      })!;
      // Four weekdays over a two-day program: each day twice.
      expect(timesAWeek(active.schedule, 2), {0: 2, 1: 2});
    });
  });

  group('programVolume by times a week', () {
    final exercises = {
      'a': exercise('a', main: [Muscle.pec]),
      'c': exercise('c', main: [Muscle.quads]),
    };

    test('each day counts its times, total and muscles alike', () {
      final volume = programVolume(
        program(id: 'p1'),
        exercises,
        timesAWeek: const {0: 2, 1: 3},
      );
      // Upper 6 sets twice, Lower 6 sets three times.
      expect(volume.total, 30);
      expect(volume.sets, {Muscle.pec: 6, Muscle.quads: 9});
    });

    test('a day done on no weekday adds nothing', () {
      final volume = programVolume(
        program(id: 'p1'),
        exercises,
        timesAWeek: const {0: 2, 1: 0},
      );
      expect(volume.total, 12);
      expect(volume.sets, {Muscle.pec: 6});
    });

    test('without times each day counts once', () {
      expect(
        programVolume(program(id: 'p1'), exercises).total,
        programVolume(
          program(id: 'p1'),
          exercises,
          timesAWeek: const {0: 1, 1: 1},
        ).total,
      );
    });
  });

  test('worked muscles: main ones busiest first, then those only '
      'assisting', () {
    final muscles = workedMuscles(
      programVolume(program(id: 'p1'), {
        'a': exercise('a', main: [Muscle.pec], secondary: [Muscle.triceps]),
        'b': exercise('b', main: [Muscle.pec], secondary: [Muscle.quads]),
        'c': exercise('c', main: [Muscle.quads], secondary: [Muscle.glute]),
        'd': exercise('d', main: [Muscle.hamstring]),
      }),
    );
    expect(muscles.main, [Muscle.pec, Muscle.quads, Muscle.hamstring]);
    expect(muscles.secondary, [Muscle.triceps, Muscle.glute]);
  });
}
