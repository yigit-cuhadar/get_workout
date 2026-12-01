import 'dart:math' as math;

import '../../exercises/domain/vocabulary.dart';
import '../../settings/domain/user_settings.dart';
import 'exercise_stats.dart';

/// Where a progression step came from, in the order they are tried.
enum StepSource {
  /// The user's pick for the exercise.
  picked,

  /// The smallest weight increase in the user's own log of the exercise.
  log,

  /// The exercise's `incrementKg`.
  exercise,

  /// The default of the exercise's equipment.
  equipment,
}

typedef ProgressionStep = ({double kg, StepSource source});

/// The weight one progression step adds to [exercise], first found: the
/// user's [picked] step, the smallest increase between consecutive
/// workouts' best sets in [history], the exercise's [incrementKg] (in lb
/// rounded to 2.5 lb, at least 2.5 lb), the default of the first of its
/// [equipment] that has one, else [unit]'s own step.
ProgressionStep progressionStep({
  required WeightUnit unit,
  double? picked,
  List<HistoryPoint> history = const [],
  double? incrementKg,
  List<Equipment> equipment = const [],
}) {
  if (picked != null && picked > 0) {
    return (kg: picked, source: StepSource.picked);
  }
  final logged = _loggedStep(history, unit);
  if (logged != null) return (kg: logged, source: StepSource.log);
  if (incrementKg != null && incrementKg > 0) {
    final kg = switch (unit) {
      WeightUnit.kg => incrementKg,
      WeightUnit.lb => unit.toKg(
        math.max(2.5, (unit.fromKg(incrementKg) / 2.5).round() * 2.5),
      ),
    };
    return (kg: kg, source: StepSource.exercise);
  }
  return (kg: equipmentStep(equipment, unit), source: StepSource.equipment);
}

/// The smallest increase between consecutive workouts' best sets, rounded
/// to the grid the user's weights show on: 0.25 kg, or half a pound. An
/// increase that rounds to nothing is no step.
double? _loggedStep(List<HistoryPoint> history, WeightUnit unit) {
  final grid = switch (unit) {
    WeightUnit.kg => 0.25,
    WeightUnit.lb => 0.5,
  };
  double? smallest;
  double? before;
  for (final point in history) {
    final kg = point.bestSet?.weightKg;
    if (kg == null || kg <= 0) continue;
    if (before != null) {
      final shown = (unit.fromKg(kg - before) / grid).round() * grid;
      if (shown > 0 && (smallest == null || shown < smallest)) {
        smallest = shown;
      }
    }
    before = kg;
  }
  return smallest == null ? null : unit.toKg(smallest);
}

/// What the gym's plates and stacks usually jump by for the first of
/// [equipment] that is loaded: bars and Smith machine 2.5 kg, dumbbells
/// 2 kg, machines 5 kg, cables 2.5 kg, kettlebells 4 kg; in pounds 5 lb,
/// machines 10 lb. [unit]'s own step for anything else.
double equipmentStep(List<Equipment> equipment, WeightUnit unit) {
  for (final item in equipment) {
    final step = switch ((item, unit)) {
      (
        Equipment.barbell ||
            Equipment.ezBar ||
            Equipment.trapBar ||
            Equipment.smithMachine ||
            Equipment.cable,
        WeightUnit.kg,
      ) =>
        2.5,
      (Equipment.dumbbell, WeightUnit.kg) => 2.0,
      (Equipment.machine, WeightUnit.kg) => 5.0,
      (Equipment.kettlebell, WeightUnit.kg) => 4.0,
      (
        Equipment.barbell ||
            Equipment.ezBar ||
            Equipment.trapBar ||
            Equipment.smithMachine ||
            Equipment.cable ||
            Equipment.dumbbell ||
            Equipment.kettlebell,
        WeightUnit.lb,
      ) =>
        unit.toKg(5),
      (Equipment.machine, WeightUnit.lb) => unit.toKg(10),
      _ => null,
    };
    if (step != null) return step;
  }
  return unit.toKg(unit.weightStep);
}

/// The steps the picker offers, in kg: 1, 2, 2.5 and 5 kg; in pounds 1,
/// 2.5, 5 and 10 lb.
List<double> stepChoices(WeightUnit unit) => switch (unit) {
  WeightUnit.kg => const [1, 2, 2.5, 5],
  WeightUnit.lb => [
    for (final lb in const [1.0, 2.5, 5.0, 10.0]) unit.toKg(lb),
  ],
};
