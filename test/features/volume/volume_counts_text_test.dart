import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/volume/presentation/volume_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ru = lookupAppLocalizations(const Locale('ru'));
  final cs = lookupAppLocalizations(const Locale('cs'));
  final pl = lookupAppLocalizations(const Locale('pl'));
  final hr = lookupAppLocalizations(const Locale('hr'));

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

  test('Croatian takes the genitive singular after a planned count ending in 1 to 4', () {
    expect(hr.progressVolumeOfPlanned('20', 21), '20 od 21 planirane serije');
    expect(hr.progressVolumeOfPlanned('20', 22), '20 od 22 planirane serije');
    expect(hr.progressVolumeOfPlanned('20', 25), '20 od 25 planiranih serija');
  });

  group('main and assisting sets', () {
    test('keep their counts in English', () {
      expect(
        en.volumeSetsAssisting('12.5', 10, 5),
        '12.5 · 10 main + 5 assisting (½)',
      );
    });

    test('follow each count\'s number in Russian', () {
      expect(
        ru.volumeSetsAssisting('21,5', 21, 1),
        '21,5 · 21 основной + 1 вспомогательный (½)',
      );
      expect(
        ru.volumeSetsAssisting('7', 5, 4),
        '7 · 5 основных + 4 вспомогательных (½)',
      );
    });

    test('follow each count\'s number in Polish', () {
      expect(
        pl.volumeSetsAssisting('2,5', 1, 3),
        '2,5 · 1 główna + 3 pomocnicze (½)',
      );
      expect(
        pl.volumeSetsAssisting('8,5', 6, 5),
        '8,5 · 6 głównych + 5 pomocniczych (½)',
      );
    });
  });
}
