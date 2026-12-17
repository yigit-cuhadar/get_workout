import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(initializeDateFormatting);

  String range(String locale, CalendarDate first, CalendarDate last) =>
      lookupAppLocalizations(
        Locale.fromSubtags(
          languageCode: locale.split('_').first,
          countryCode: locale.split('_').elementAtOrNull(1),
        ),
      ).dateRange(first, last);

  final sameMonth = (CalendarDate(2026, 12, 14), CalendarDate(2026, 12, 20));

  test('puts a week in one month where the locale writes its day', () {
    final expected = {
      'en': 'Dec 14–20',
      'de': '14.–20. Dez.',
      'fi': '14.–20.12.',
      'hu': 'dec. 14–20.',
      'ja': '12月14日〜20日',
      'ko': '12월 14일–20일',
      'zh': '12月14日–20日',
      'zh_TW': '12月14日–20日',
      'ar': '14–20 ديسمبر',
      'pt': '14–20 de dez.',
      'he': '14–20 בדצמ׳',
    };
    for (final MapEntry(key: locale, value: text) in expected.entries) {
      expect(range(locale, sameMonth.$1, sameMonth.$2), text, reason: locale);
    }
  });

  test('writes both ends in full across two months', () {
    final (first, last) = (
      CalendarDate(2026, 10, 26),
      CalendarDate(2026, 11, 1),
    );
    expect(range('en', first, last), 'Oct 26–Nov 1');
    expect(range('de', first, last), '26. Okt.–1. Nov.');
    expect(range('ja', first, last), '10月26日〜11月1日');
  });

  test('writes both ends in full across two years', () {
    final (first, last) = (
      CalendarDate(2026, 12, 28),
      CalendarDate(2027, 1, 3),
    );
    expect(range('en', first, last), 'Dec 28–Jan 3');
    expect(range('ar', first, last), '28 ديسمبر–3 يناير');
  });
}
