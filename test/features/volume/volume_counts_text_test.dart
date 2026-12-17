import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/volume/presentation/volume_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ru = lookupAppLocalizations(const Locale('ru'));
  final cs = lookupAppLocalizations(const Locale('cs'));

  group('done of planned sets', () {
    test('groups the planned count in the language', () {
      expect(
        en.progressVolumeOfPlanned('23', 1200),
        '23 of 1,200 planned sets',
      );
    });

    test('follows the planned count\'s number in Russian', () {
      expect(
        ru.progressVolumeOfPlanned('23', 81),
        '23 из 81 запланированного подхода',
      );
      expect(
        ru.progressVolumeOfPlanned('20', 22),
        '20 из 22 запланированных подходов',
      );
      expect(
        ru.progressVolumeOfPlanned('20', 25),
        '20 из 25 запланированных подходов',
      );
    });
  });

  test('a fractional set count takes its own form in Czech', () {
    expect(cs.setsText(17.5), '17,5 série');
    expect(cs.setsText(3), '3 série');
    expect(cs.setsText(5), '5 sérií');
  });
}
