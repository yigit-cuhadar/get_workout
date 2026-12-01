import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/muscle_volume.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

void main() {
  test('a set counts 1 for each main and 0.5 for each secondary muscle', () {
    expect(
      muscleSets(
        main: [Muscle.pec],
        secondary: [Muscle.triceps, Muscle.frontDelt],
        sets: 3,
      ),
      {Muscle.pec: 3.0, Muscle.triceps: 1.5, Muscle.frontDelt: 1.5},
    );
  });

  test('no sets give every muscle none', () {
    expect(
      muscleSets(main: [Muscle.lat], secondary: [Muscle.biceps], sets: 0),
      {Muscle.lat: 0.0, Muscle.biceps: 0.0},
    );
  });

  test('adds muscle by muscle', () {
    final total = {Muscle.pec: 2.0};
    addMuscleSets(total, {Muscle.pec: 1.5, Muscle.lat: 1.0});
    expect(total, {Muscle.pec: 3.5, Muscle.lat: 1.0});
  });

  group('splitFreeMuscles', () {
    double setsOf(({Muscle muscle, double sets}) m) => m.sets;
    List<({Muscle muscle, double sets})> list(List<double> sets) => [
      for (final (i, n) in sets.indexed) (muscle: Muscle.values[i], sets: n),
    ];

    test('keeps the three with the most sets open, the rest locked', () {
      final muscles = list([5, 12, 3, 9, 1]);
      final split = splitFreeMuscles(muscles, setsOf);
      expect(split.open, [muscles[0], muscles[1], muscles[3]]);
      expect(split.locked, [muscles[2], muscles[4]]);
    });

    test('equal sets stay in the order given', () {
      final muscles = list([4, 4, 4, 4, 4]);
      final split = splitFreeMuscles(muscles, setsOf);
      expect(split.open, muscles.take(3));
      expect(split.locked, muscles.skip(3));
    });

    test('locks the untrained ones too once four are trained', () {
      final muscles = list([8, 6, 4, 2, 0, 0]);
      final split = splitFreeMuscles(muscles, setsOf);
      expect(split.open, muscles.take(3));
      expect(split.locked, muscles.skip(3));
    });

    test('locks nothing with fewer than four muscles trained', () {
      final muscles = list([8, 6, 4, 0, 0, 0]);
      final split = splitFreeMuscles(muscles, setsOf);
      expect(split.open, muscles);
      expect(split.locked, isEmpty);
      expect(
        splitFreeMuscles(<({Muscle muscle, double sets})>[], setsOf).open,
        isEmpty,
      );
    });
  });
}
