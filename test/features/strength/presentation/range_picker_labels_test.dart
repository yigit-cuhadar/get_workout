import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/strength/domain/strength.dart';
import 'package:get_workout/features/strength/presentation/strength_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr', 'uk',
};

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/forge_ui/Geist');
    for (final weight in ['Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('packages/forge_ui/fonts/Geist-$weight.ttf'),
      );
    }
    await loader.load();
  });

  // The Strength and Body pages' private range pickers build this same
  // control from the same label and lock rule.
  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    StrengthRange range, {
    required bool premium,
    required bool bold,
  }) async {
    tester.view
      ..physicalSize = const Size(1206, 2622)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppPreset.slate.lightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(boldText: bold),
          child: Localizations.override(
            context: context,
            locale: locale,
            delegates: const [AppLocalizations.delegate],
            child: child,
          ),
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Builder(
              builder: (context) => ForgeSegmentedControl<StrengthRange>(
                segments: [
                  for (final option in StrengthRange.values)
                    ForgeSegment(
                      value: option,
                      label: AppLocalizations.of(context).rangeName(option),
                      locked: option != range && option.lockedFor(premium),
                    ),
                ],
                selected: range,
                onChanged: (_) {},
                onLocked: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final bold in [false, true]) {
    for (final premium in [false, true]) {
      testWidgets('in every language the range picker shows its labels whole '
          '${premium ? 'as Premium' : 'with locks'}'
          '${bold ? ' in bold text' : ''}', (tester) async {
        for (final locale in AppLocalizations.supportedLocales) {
          if (!_geist.contains(locale.languageCode)) continue;
          final l10n = await AppLocalizations.delegate.load(locale);
          for (final range in StrengthRange.values) {
            await pump(tester, locale, range, premium: premium, bold: bold);
            expect(tester.takeException(), isNull);
            for (final option in StrengthRange.values) {
              final label = l10n.rangeName(option);
              expect(
                tester
                    .renderObject<RenderParagraph>(find.text(label))
                    .didExceedMaxLines,
                isFalse,
                reason: '$locale, ${range.name} chosen: $label',
              );
            }
          }
        }
      });
    }
  }
}
