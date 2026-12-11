import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';
import 'package:get_workout/features/programs/domain/catalogue_queries.dart';
import 'package:get_workout/features/programs/presentation/plan_answers.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final profile = TrainingProfile(
    goal: Goal.getStronger,
    level: Level.intermediate,
    daysPerWeek: 4,
    equipment: EquipmentProfile.fullGym.equipment,
  );

  group('preparingLines', () {
    test('each answer over its decision, then the program', () {
      expect(
        l10n.preparingLines(
          profile: profile,
          obstacle: Obstacle.progress,
          choices: 419,
          program: 'Upper / Lower',
        ),
        [
          (caption: 'Goal · Get stronger', title: 'Heavy compound lifts first'),
          (caption: 'Intermediate', title: 'Weights up in small steps'),
          (caption: 'Full gym', title: '419 exercises to choose from'),
          (
            caption: "I couldn't see my progress",
            title: 'Strength lines on your main lifts',
          ),
          (caption: 'Your program', title: 'Upper / Lower'),
        ],
      );
    });

    test('missing answers are skipped; the program is still chosen', () {
      expect(
        l10n.preparingLines(
          profile: const TrainingProfile(level: Level.beginner),
          obstacle: null,
          choices: null,
          program: null,
        ),
        [
          (caption: 'Beginner', title: 'A few basic lifts to start'),
          (caption: 'Your program', title: 'Choosing your program…'),
        ],
      );
    });

    test('custom equipment is named so, once its exercises are counted', () {
      final lines = l10n.preparingLines(
        profile: const TrainingProfile(equipment: {Equipment.dumbbell}),
        obstacle: null,
        choices: 1,
        program: 'P',
      );
      expect(lines.first, (
        caption: l10n.profileEquipmentCustom,
        title: '1 exercise to choose from',
      ));
    });
  });

  group('fitLines', () {
    test('only the answers the program matches, then the obstacle', () {
      expect(
        l10n.fitLines(
          profile: profile,
          reasons: const [MatchReason.goal, MatchReason.days],
          obstacle: Obstacle.time,
        ),
        [
          (
            caption: 'Goal · Get stronger',
            title: 'The big lifts come first, heavy',
          ),
          (caption: '4 days', title: '4 workouts a week, each muscle twice'),
          (caption: 'I had little time', title: "Each workout's length shown"),
        ],
      );
    });

    test('the level joins the days when it matches too; two days are '
        'full-body', () {
      expect(
        l10n.fitLines(
          profile: TrainingProfile(
            level: Level.beginner,
            daysPerWeek: 2,
            equipment: EquipmentProfile.dumbbells.equipment,
          ),
          reasons: const [
            MatchReason.level,
            MatchReason.days,
            MatchReason.equipment,
          ],
          obstacle: null,
        ),
        [
          (
            caption: '2 days a week · Beginner',
            title: 'Two full-body workouts a week',
          ),
          (
            caption: 'Dumbbells and a bench',
            title: 'Only exercises your equipment allows',
          ),
        ],
      );
    });
  });
}
