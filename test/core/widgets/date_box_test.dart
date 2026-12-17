import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/core/widgets/date_box.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../component_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    // As lib/app/bootstrap.dart sets it.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  });

  // Thursday.
  final thursday = DateTime(2026, 12, 17);

  test('shows the short weekday, narrow where that is too wide', () {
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
      expect(dateBoxWeekday(locale, thursday), text, reason: locale);
    }
  });

  test('every narrow weekday of a narrowed language is its own', () {
    for (final locale in ['ar', 'he', 'th', 'vi']) {
      final week = {
        for (var day = 14; day < 21; day++)
          dateBoxWeekday(locale, DateTime(2026, 12, day)),
      };
      expect(week, hasLength(7), reason: locale);
    }
  });

  for (final (locale, shown, label) in [
    ('en', 'Thu', 'Thursday, December 17'),
    ('ar', 'خ', 'الخميس، 17 ديسمبر'),
  ]) {
    testWidgets('a row reads out its full date in $locale', (tester) async {
      await pumpComponent(
        tester,
        ListRowCard(
          children: [
            Builder(
              builder: (context) => ListRow(
                leading: DateBox(AppLocalizations.of(context), thursday),
                title: 'Lower 1',
              ),
            ),
          ],
        ),
        locale: Locale(locale),
      );
      expect(find.text(shown), findsOneWidget);
      // The row reads as one: the full date, then its title.
      expect(
        tester.getSemantics(find.byType(DateBox)).label,
        '$label\nLower 1',
      );
      // The row still styles its title as a dated one.
      final title = tester.widget<Text>(find.text('Lower 1'));
      final theme = Theme.of(tester.element(find.text('Lower 1')));
      expect(title.style!.fontSize, theme.textTheme.titleMedium!.fontSize);
    });
  }
}
