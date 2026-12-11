import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/catalogue_program.dart';
import 'package:get_workout/features/programs/domain/plan_header.dart';
import 'package:get_workout/features/programs/domain/program.dart';

import 'fixtures.dart';

void main() {
  String dayN(int index) => 'Day ${index + 1}';

  group('planHeader', () {
    test("from the card's day list, before the days are read", () {
      final program = CatalogueProgram(
        id: 'ul',
        premium: false,
        level: card('x').level,
        goal: card('x').goal,
        daysPerWeek: 4,
        lengthWeeks: 8,
        minutes: (min: 34, max: 51),
        dayList: const [
          CatalogueDay(name: 'Upper 1', exercises: 7),
          CatalogueDay(name: 'Lower 1', exercises: 6),
          CatalogueDay(name: 'Upper 2', exercises: 7),
          CatalogueDay(name: 'Lower 2', exercises: 6),
        ],
        equipmentProfile: card('x').equipmentProfile,
        order: 1,
        l10n: card('x').l10n,
      );

      final header = planHeader(program, defaultName: dayN);

      expect(header.week, {1: 'U1', 2: 'L1', 4: 'U2', 5: 'L2'});
      expect(header.minutes, (min: 34, max: 51));
      expect(header.weeks, 8);
      expect(header.weeklySets, isNull);
    });

    test('from the days once read: their names and their sets', () {
      const days = [
        ProgramDay(
          name: 'Push A',
          items: [
            ProgramItem(exerciseId: 'a', sets: 4, restS: 90),
            ProgramItem(exerciseId: 'b', sets: 3, restS: 60),
          ],
        ),
        ProgramDay(items: [ProgramItem(exerciseId: 'c', sets: 5, restS: 90)]),
      ];

      final header = planHeader(card('x'), days: days, defaultName: dayN);

      expect(header.week, {1: 'PA', 4: 'D2'});
      expect(header.weeklySets, 12);
      expect(header.weeks, isNull);
      expect(header.minutes, isNull);
    });

    test('no days known, no week', () {
      expect(planHeader(card('x'), defaultName: dayN).week, isEmpty);
    });
  });

  group('dayShortName', () {
    test('first letters, numbers whole, at most three characters', () {
      expect(dayShortName('Upper 1', 'Day 1'), 'U1');
      expect(dayShortName('full body', 'Day 1'), 'FB');
      expect(dayShortName('Day 12', 'Day 1'), 'D12');
      expect(dayShortName('Push Pull Legs Arms', 'Day 1'), 'PPL');
    });

    test('a blank name shortens the fallback', () {
      expect(dayShortName('  ', 'Day 3'), 'D3');
    });
  });
}
