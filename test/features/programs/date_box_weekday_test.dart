import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(initializeDateFormatting);

  String weekday(String locale, DateTime date) => lookupAppLocalizations(
    Locale.fromSubtags(
      languageCode: locale.split('_').first,
      countryCode: locale.split('_').elementAtOrNull(1),
    ),
  ).dateBoxWeekday(date);

  test('a date box shows the short weekday, narrow where that is too wide', () {
    // Thursday.
    final date = DateTime(2026, 12, 17);
    final expected = {
      'en': 'Thu',
      'de': 'Do',
      'pl': 'czw.',
      'ru': 'чт',
      'zh': '周四',
      'zh_TW': '週四',
      'ja': '木',
      'hi': 'गुरु',
      'ar': 'خ',
      'he': 'ה׳',
      'th': 'พฤ',
      'vi': 'T5',
    };
    for (final MapEntry(key: locale, value: text) in expected.entries) {
      expect(weekday(locale, date), text, reason: locale);
    }
  });

  test('every narrow weekday of a narrowed language is its own', () {
    for (final locale in ['ar', 'he', 'th', 'vi']) {
      final week = {
        for (var day = 14; day < 21; day++)
          weekday(locale, DateTime(2026, 12, day)),
      };
      expect(week, hasLength(7), reason: locale);
    }
  });
}
