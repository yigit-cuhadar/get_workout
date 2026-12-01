import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/progression_step.dart';

void main() {
  const kg = WeightUnit.kg;
  const lb = WeightUnit.lb;

  HistoryPoint point(int day, double? weight) => HistoryPoint(
    date: DateTime(2026, 11, day),
    workoutId: 'w$day',
    bestSet: (weightKg: weight, reps: 8, durationS: null),
  );

  group('the step', () {
    test('is the user\'s pick first', () {
      expect(
        progressionStep(
          unit: kg,
          picked: 1,
          history: [point(1, 20), point(2, 24)],
          incrementKg: 5,
          equipment: const [Equipment.barbell],
        ),
        (kg: 1.0, source: StepSource.picked),
      );
    });

    test('is the smallest increase in the log next', () {
      final step = progressionStep(
        unit: kg,
        history: [
          point(1, 24),
          point(2, 26),
          point(3, 26),
          point(4, 24),
          point(5, 28),
          point(6, 30),
        ],
        incrementKg: 5,
      );
      expect(step, (kg: 2.0, source: StepSource.log));
    });

    test(
      'ignores drops, repeats, tiny changes and points without a weight',
      () {
        final step = progressionStep(
          unit: kg,
          history: [
            point(1, 24),
            point(2, null),
            point(3, 24.1),
            point(4, 22),
            point(5, 27),
          ],
          incrementKg: 5,
        );
        expect(step, (kg: 5.0, source: StepSource.log));
      },
    );

    test('is the exercise\'s increment without a log', () {
      expect(
        progressionStep(
          unit: kg,
          history: [point(1, 24)],
          incrementKg: 1.25,
          equipment: const [Equipment.dumbbell],
        ),
        (kg: 1.25, source: StepSource.exercise),
      );
    });

    test('rounds the exercise\'s increment to 2.5 lb, at least 2.5 lb', () {
      expect(
        lb.fromKg(progressionStep(unit: lb, incrementKg: 2.5).kg),
        closeTo(5, 1e-9),
      );
      expect(
        lb.fromKg(progressionStep(unit: lb, incrementKg: 0.5).kg),
        closeTo(2.5, 1e-9),
      );
    });

    test('is the equipment\'s last', () {
      expect(progressionStep(unit: kg, equipment: const [Equipment.dumbbell]), (
        kg: 2.0,
        source: StepSource.equipment,
      ));
    });

    test('ignores a zero or negative pick and increment', () {
      expect(
        progressionStep(
          unit: kg,
          picked: 0,
          incrementKg: -1,
          equipment: const [Equipment.machine],
        ),
        (kg: 5.0, source: StepSource.equipment),
      );
    });
  });

  group('the equipment\'s step', () {
    test('in kg', () {
      double step(Equipment e) => equipmentStep([e], kg);
      expect(step(Equipment.barbell), 2.5);
      expect(step(Equipment.ezBar), 2.5);
      expect(step(Equipment.trapBar), 2.5);
      expect(step(Equipment.smithMachine), 2.5);
      expect(step(Equipment.cable), 2.5);
      expect(step(Equipment.dumbbell), 2);
      expect(step(Equipment.machine), 5);
      expect(step(Equipment.kettlebell), 4);
    });

    test('in lb', () {
      double step(Equipment e) => lb.fromKg(equipmentStep([e], lb));
      expect(step(Equipment.barbell), closeTo(5, 1e-9));
      expect(step(Equipment.dumbbell), closeTo(5, 1e-9));
      expect(step(Equipment.machine), closeTo(10, 1e-9));
    });

    test('takes the first piece of equipment that has one', () {
      expect(equipmentStep(const [Equipment.bench, Equipment.machine], kg), 5);
    });

    test('falls back to the unit\'s step', () {
      expect(equipmentStep(const [], kg), 2.5);
      expect(equipmentStep(const [Equipment.bodyweight], kg), 2.5);
      expect(lb.fromKg(equipmentStep(const [], lb)), closeTo(5, 1e-9));
    });
  });

  test('the choices offered are 1, 2, 2.5 and 5 kg, or in lb', () {
    expect(stepChoices(kg), [1, 2, 2.5, 5]);
    expect(
      [for (final v in stepChoices(lb)) lb.fromKg(v)],
      [
        closeTo(1, 1e-9),
        closeTo(2.5, 1e-9),
        closeTo(5, 1e-9),
        closeTo(10, 1e-9),
      ],
    );
  });
}
