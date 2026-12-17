import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/body/presentation/body_text.dart';
import 'package:get_workout/features/cardio/domain/cardio_session.dart';
import 'package:get_workout/features/cardio/presentation/cardio_text.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/strength/presentation/strength_text.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/presentation/workout_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  const lri = '\u2066';
  const pdi = '\u2069';

  group('a figure with a Latin unit or symbol in Arabic and Hebrew', () {
    for (final code in ['ar', 'he']) {
      final l10n = lookupAppLocalizations(Locale(code));

      test('$code: cardio distance, calories and heart rate', () {
        expect(l10n.distanceText(5, DistanceUnit.km), '${lri}5 km$pdi');
        expect(l10n.kcalText(300), allOf(startsWith(lri), endsWith(pdi)));
        expect(l10n.bpmText(140), allOf(startsWith(lri), endsWith(pdi)));
      });

      test('$code: body weight and length', () {
        expect(l10n.bodyWeight(80, WeightUnit.kg), '${lri}80 kg$pdi');
        expect(l10n.bodyLength(90, LengthUnit.cm), '${lri}90 cm$pdi');
      });

      test('$code: a set without its unit, RPE and RIR', () {
        expect(
          l10n.setText(
            const WorkoutSet(weightKg: 60, reps: 8),
            LoggingType.weightReps,
            WeightUnit.kg,
          ),
          '${lri}60 × 8$pdi',
        );
        const hard = WorkoutSet(rir: 1);
        expect(l10n.effortText(hard, EffortScale.rpe), '${lri}RPE 9$pdi');
        expect(l10n.effortText(hard, EffortScale.rir), '${lri}RIR 1$pdi');
      });

      test('$code: a strength session with its e1RM', () {
        final point = HistoryPoint(
          date: DateTime(2026, 12, 16),
          workoutId: 'w',
          bestE1rmKg: 104,
          bestSet: (weightKg: 82.5, reps: 8, durationS: null),
        );
        expect(
          l10n.sessionText(point, LoggingType.weightReps, WeightUnit.kg),
          allOf(startsWith(lri), endsWith('e1RM 104$pdi')),
        );
      });

      test('$code: messages isolate their own figures', () {
        expect(l10n.summaryGainReps(3), contains('$lri+3$pdi'));
        expect(l10n.effortRepsLeftPlus(5), contains('${lri}5+$pdi'));
        expect(l10n.effortRpeSixOrLess, startsWith('${lri}RPE 6$pdi'));
        expect(l10n.pickerSwapLogged(4), contains('${lri}1–4$pdi'));
        expect(l10n.pickerSwapBothLogged(1, 4), contains('${lri}1–4$pdi'));
      });
    }
  });

  test('a from–to line takes its unit once, beside "to" only in RTL', () {
    String line(String code, String Function(AppLocalizations) unit) {
      final l10n = lookupAppLocalizations(Locale(code));
      return l10n.bodyFromToWithUnit(
        '80',
        '82',
        (text) => l10n.bodyQuantity(text, unit(l10n)),
      );
    }

    final tr = lookupAppLocalizations(const Locale('tr'));
    expect(
      tr.bodyFromToWithUnit('22,1', '20,5', tr.bodyFatValue),
      '%22,1 → 20,5',
    );
    expect(line('en', (l10n) => l10n.unitKg), '80 → 82 kg');
    expect(line('ar', (l10n) => l10n.unitKg), 'من 80 إلى ${lri}82 kg$pdi');
    expect(line('he', (l10n) => l10n.unitKg), '${lri}80 → ${lri}82 kg$pdi$pdi');
  });

  test('a left-to-right language is left as it is', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(l10n.distanceText(5, DistanceUnit.km), '5 km');
    expect(l10n.bodyWeight(80, WeightUnit.kg), '80 kg');
    expect(l10n.effortText(const WorkoutSet(rir: 1), EffortScale.rpe), 'RPE 9');
  });
}
