import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/presentation/catalogue_text.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/presentation/workout_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

import 'fixtures.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ja = lookupAppLocalizations(const Locale('ja'));

  test('a program item joins its parts with the language\'s separator', () {
    final goal = item('a', targetKg: 60);
    expect(en.itemSummary(goal, WeightUnit.kg), '3 × 8–12 · 60 kg');
    expect(ja.itemSummary(goal, WeightUnit.kg), '3 × 8〜12・60 kg');
  });

  test('a drop set joins its drops with the language\'s separator', () {
    const set = WorkoutSet(
      weightKg: 80,
      reps: 6,
      drops: [Drop(weightKg: 60, reps: 8)],
    );
    expect(
      en.setWithDropsText(set, LoggingType.weightReps, WeightUnit.kg),
      '80 kg × 6 · 60 × 8',
    );
    expect(
      ja.setWithDropsText(set, LoggingType.weightReps, WeightUnit.kg),
      '80 kg × 6・60 × 8',
    );
  });

  test('a catalogue row joins its facts with the language\'s separator', () {
    final program = card('p', level: Level.intermediate, lengthWeeks: 8);
    expect(en.catalogueRowFacts(program), '3 days · Intermediate · 8 weeks');
    expect(ja.catalogueRowFacts(program), '3日・中級・8週間');
  });
}
