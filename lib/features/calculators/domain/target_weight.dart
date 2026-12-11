import '../../settings/domain/user_settings.dart';
import 'calories.dart';

/// When a target weight is reached at the calories calculator's weekly
/// change ([weeklyChangeKg]) of [rateKg]: after [weeks] whole weeks, on
/// [date].
typedef TargetWeightEstimate = ({int weeks, DateTime date, double rateKg});

/// Weights closer than this are the same on every ruler (0.1 kg or lb).
const _sameKg = 0.01;

/// The estimate of going from [weightKg] to [targetKg] from [today] (a
/// local day), losing or gaining at the rate of [unit] users; null when
/// they are the same.
TargetWeightEstimate? estimateTargetWeight({
  required double weightKg,
  required double targetKg,
  required WeightUnit unit,
  required DateTime today,
}) {
  final change = targetKg - weightKg;
  if (change.abs() < _sameKg) return null;
  final rates = weeklyChangeKg(unit);
  final perWeek = change < 0 ? rates.lose : rates.gain;
  // Rounding errors of unit conversions must not add a week.
  final weeks = (change.abs() / perWeek - 1e-9).ceil();
  return (
    weeks: weeks,
    date: DateTime(today.year, today.month, today.day + weeks * 7),
    rateKg: perWeek,
  );
}
