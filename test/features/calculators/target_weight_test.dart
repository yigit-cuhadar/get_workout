import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/calculators/domain/target_weight.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';

void main() {
  final today = DateTime(2026, 12, 11);

  test('the same weight has no estimate', () {
    expect(
      estimateTargetWeight(
        weightKg: 80,
        targetKg: 80.005,
        unit: WeightUnit.kg,
        today: today,
      ),
      isNull,
    );
  });

  test('losing goes at 0.5 kg a week, rounded up to whole weeks', () {
    final estimate = estimateTargetWeight(
      weightKg: 80,
      targetKg: 75.2,
      unit: WeightUnit.kg,
      today: today,
    )!;
    expect(estimate.weeks, 10);
    expect(estimate.rateKg, 0.5);
    expect(estimate.date, DateTime(2027, 2, 19));
  });

  test('gaining goes at 0.25 kg a week', () {
    final estimate = estimateTargetWeight(
      weightKg: 60,
      targetKg: 62,
      unit: WeightUnit.kg,
      today: today,
    )!;
    expect(estimate.weeks, 8);
    expect(estimate.rateKg, 0.25);
    expect(estimate.date, DateTime(2027, 2, 5));
  });

  test('pound users lose 1 lb and gain 0.5 lb a week, without a week '
      'added by the conversion', () {
    final lose = estimateTargetWeight(
      weightKg: WeightUnit.lb.toKg(180),
      targetKg: WeightUnit.lb.toKg(170),
      unit: WeightUnit.lb,
      today: today,
    )!;
    expect(lose.weeks, 10);
    expect(lose.rateKg, WeightUnit.lb.toKg(1));

    final gain = estimateTargetWeight(
      weightKg: WeightUnit.lb.toKg(150),
      targetKg: WeightUnit.lb.toKg(153),
      unit: WeightUnit.lb,
      today: today,
    )!;
    expect(gain.weeks, 6);
  });

  test('the date is a calendar day across a clock change', () {
    final estimate = estimateTargetWeight(
      weightKg: 80,
      targetKg: 78,
      unit: WeightUnit.kg,
      today: DateTime(2027, 3, 20),
    )!;
    expect(estimate.date, DateTime(2027, 4, 17));
  });
}
