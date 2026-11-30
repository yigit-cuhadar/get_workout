import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

import 'fixtures.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('names each day done other than once', () {
    expect(
      l10n.volumeBasis(program(id: 'p1'), const {0: 2, 1: 2}),
      'By your training days · Upper ×2, Lower ×2',
    );
    expect(
      l10n.volumeBasis(program(id: 'p1'), const {0: 1, 1: 0}),
      'By your training days · Lower ×0',
    );
  });

  test('a day without a name by its number', () {
    final unnamed = Program(
      name: 'Full Body',
      days: [
        ProgramDay(items: [item('a')]),
      ],
    );
    expect(
      l10n.volumeBasis(unnamed, const {0: 3}),
      'By your training days · Day 1 ×3',
    );
  });

  test('each day once without times or with every day once', () {
    expect(l10n.volumeBasis(program(id: 'p1'), null), 'Each day once a week');
    expect(
      l10n.volumeBasis(program(id: 'p1'), const {0: 1, 1: 1}),
      'Each day once a week',
    );
  });
}
