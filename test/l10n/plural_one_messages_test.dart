import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  final ru = lookupAppLocalizations(const Locale('ru'));
  final uk = lookupAppLocalizations(const Locale('uk'));
  final hr = lookupAppLocalizations(const Locale('hr'));

  String texts(String Function(int) message) =>
      [1, 21, 81].map(message).join(' | ');

  test('the plan\'s total of sets', () {
    expect(texts(uk.planSetsTotal), 'усього 1 | усього 21 | усього 81');
  });

  test('the days a step goal was reached of', () {
    expect(
      texts((days) => hr.stepsReachedDays(1, days)),
      '1 od 1 dana | 1 od 21 dana | 1 od 81 dana',
    );
  });

  test('the sets a swap keeps', () {
    const rest = '; остальные перейдут к новому упражнению.';
    expect(
      texts(ru.pickerSwapLogged),
      'Записан 1 подход$rest | Записан 21 подход$rest | '
      'Записан 81 подход$rest',
    );
    expect(
      uk.pickerSwapLogged(21),
      '21 підхід записано; решта перейде до нової вправи.',
    );
    expect(
      hr.pickerSwapLogged(21),
      'Zapisana je 21 serija; ostalo prelazi na novu vježbu.',
    );
    expect(uk.pickerSwapLogged(5), startsWith('Підходи 1–5 записано'));
  });

  test('the warm-ups and sets a swap keeps', () {
    expect(
      ru.pickerSwapBothLogged(1, 21),
      '1 разминочный подход и 21 подход записаны; '
      'остальные перейдут к новому упражнению.',
    );
    expect(uk.pickerSwapBothLogged(2, 81), contains('і 81 підхід записано'));
    expect(hr.pickerSwapBothLogged(1, 1), contains('i 1 serija;'));
  });
}
