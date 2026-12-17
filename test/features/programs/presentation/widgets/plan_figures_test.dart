import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/programs/presentation/widgets/plan_figures.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr',
};

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/forge_ui/Geist');
    for (final weight in ['Regular', 'SemiBold']) {
      loader.addFont(
        rootBundle.load('packages/forge_ui/fonts/Geist-$weight.ttf'),
      );
    }
    await loader.load();
  });

  /// The plan page's three figures in [locale], on an iPhone 17's width
  /// inside the stage's padding.
  Future<List<(String, String)>> pump(
    WidgetTester tester,
    Locale locale,
  ) async {
    tester.view
      ..physicalSize = const Size(1206, 2622)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final l10n = await AppLocalizations.delegate.load(locale);
    final figures = [
      (l10n.catalogueMinutesSpan(34, 51), l10n.planPerWorkout),
      (l10n.progressWeeks(10), l10n.planProgramLength),
      ('81', l10n.planSetsAWeek(81)),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppPreset.slate.lightTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            child: Column(children: [PlanFigures(figures, muted: Colors.grey)]),
          ),
        ),
      ),
    );
    return figures;
  }

  double fontSize(WidgetTester tester, String figure) =>
      tester.widget<Text>(find.text(figure)).style!.fontSize!;

  testWidgets('in English the figures keep their full size', (tester) async {
    final figures = await pump(tester, const Locale('en'));

    for (final (figure, _) in figures) {
      expect(fontSize(tester, figure), 20);
    }
  });

  testWidgets('in every language the figures stay on one line, one size, '
      'their captions in line', (tester) async {
    final shrunk = <String>[];
    for (final locale in AppLocalizations.supportedLocales) {
      if (!_geist.contains(locale.languageCode)) continue;
      final figures = await pump(tester, locale);

      final heights = {
        for (final (figure, _) in figures)
          tester.getSize(find.text(figure)).height,
      };
      final sizes = {
        for (final (figure, _) in figures) fontSize(tester, figure),
      };
      final captionTops = {
        for (final (_, caption) in figures)
          tester.getTopLeft(find.text(caption)).dy,
      };
      expect(heights, hasLength(1), reason: '$locale');
      expect(sizes, hasLength(1), reason: '$locale');
      expect(captionTops, hasLength(1), reason: '$locale');
      // One line: no taller than the font's line.
      expect(heights.single, lessThanOrEqualTo(sizes.single * 1.3 + 1));
      if (sizes.single < 20) shrunk.add('$locale');
    }
    // "10 semanas" and its like no longer fit at full size.
    expect(shrunk, containsAll(['es', 'fr', 'it', 'pt', 'ro']));
  });
}
