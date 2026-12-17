import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    // As lib/app/bootstrap.dart sets it.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  });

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

  test('names the month once in every shipped locale', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final name = l10n.localeName;
      final monthDay = DateFormat.MMMd(name);
      final (first, last) = sameMonth;
      final text = l10n.dateRange(first, last);
      final bothInFull = l10n.progressWeekRange(
        monthDay.format(first.toLocalDateTime()),
        monthDay.format(last.toLocalDateTime()),
      );
      expect(text, isNot(bothInFull), reason: name);
      // Quoted so intl takes the field as a pattern, not as a skeleton
      // with its own standalone form ("Thg 12" for "thg 12").
      final monthField = RegExp('M+').firstMatch(monthDay.pattern!)![0]!;
      final month = DateFormat(
        "'<'$monthField'>'",
        name,
      ).format(first.toLocalDateTime()).replaceAll(RegExp('[<>]'), '');
      expect(month.allMatches(text), hasLength(1), reason: '$name: $text');
    }
  });

  test('writes one date when the range is a single day', () {
    final day = CalendarDate(2026, 12, 31);
    expect(range('en', day, day), 'Dec 31');
    expect(range('de', day, day), '31. Dez.');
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
