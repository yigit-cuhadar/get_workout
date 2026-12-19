import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/programs/presentation/widgets/plan_figures.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../text_scalers.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr', 'uk',
};

/// iOS's Thai and Japanese fonts on a Mac: Thonburi and Hiragino Sans.
const _fallbacks = [
  ('ThonburiUI', '/System/Library/Fonts/ThonburiUI.ttc'),
  ('HiraginoSans', '/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc'),
];

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/forge_ui/Geist');
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('packages/forge_ui/fonts/Geist-$weight.ttf'),
      );
    }
    await loader.load();
    // iOS's fonts for Thai and Japanese, where this machine has them: the
    // app's font has neither script and the phone falls back to these.
    for (final (family, path) in _fallbacks) {
      if (!File(path).existsSync()) continue;
      final fallback = FontLoader(family)
        ..addFont(
          Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
        );
      await fallback.load();
    }
  });

  /// The plan page's three figures in [locale], on an iPhone 17's width
  /// inside the stage's padding, under [scaler] and in bold if [bold];
  /// letters the app's font lacks fall back to [_fallbacks].
  Future<List<(String, String)>> pump(
    WidgetTester tester,
    Locale locale, {
    TextScaler scaler = TextScaler.noScaling,
    bool bold = false,
  }) async {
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: scaler, boldText: bold),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                fontFamilyFallback: [
                  for (final (family, _) in _fallbacks) family,
                ],
              ),
              child: Column(
                children: [PlanFigures(figures, muted: Colors.grey)],
              ),
            ),
          ),
        ),
      ),
    );
    return figures;
  }

  double fontSize(WidgetTester tester, String figure) =>
      tester.widget<Text>(find.text(figure)).style!.fontSize!;

  /// Each of [figures] drawn whole, at one size, their captions in line;
  /// returns that size.
  double checkRow(
    WidgetTester tester,
    List<(String, String)> figures,
    String reason,
  ) {
    expect(tester.takeException(), isNull, reason: reason);
    for (final (figure, _) in figures) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(figure));
      // Nothing clipped: every character but a space at a line's end, where
      // it may hang, is inside the paragraph's box.
      for (var i = 0; i < figure.length; i++) {
        if (figure[i] == ' ') continue;
        for (final box in paragraph.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: i + 1),
        )) {
          expect(
            box.right,
            lessThanOrEqualTo(paragraph.size.width + 0.01),
            reason: '$reason: $figure',
          );
        }
      }
    }
    final sizes = {for (final (figure, _) in figures) fontSize(tester, figure)};
    final captionTops = {
      for (final (_, caption) in figures)
        tester.getTopLeft(find.text(caption)).dy,
    };
    expect(sizes, hasLength(1), reason: reason);
    expect(captionTops, hasLength(1), reason: reason);
    return sizes.single;
  }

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

      final size = checkRow(tester, figures, '$locale');
      for (final (figure, _) in figures) {
        // One line: no taller than the font's line.
        expect(
          tester.getSize(find.text(figure)).height,
          lessThanOrEqualTo(size * 1.3 + 1),
          reason: '$locale',
        );
      }
      if (size < 20) shrunk.add('$locale');
    }
    // "10 semanas" and its like no longer fit at full size.
    expect(shrunk, containsAll(['es', 'fr', 'it', 'pt', 'ro']));
  });

  for (final (name, scaler, bold) in [
    ('bold text', TextScaler.noScaling, true),
    ('text scale 1.3', const TextScaler.linear(1.3), false),
    ('text scale 2', const TextScaler.linear(2), false),
    ('a non-linear text scale', const NonLinearScaler(), false),
  ]) {
    testWidgets('under $name, in every language nothing is clipped, the '
        'figures share one size no smaller than at scale 1 and the captions '
        'stay in line', (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        if (!_geist.contains(locale.languageCode)) continue;
        final plain = checkRow(tester, await pump(tester, locale), '$locale');
        final figures = await pump(tester, locale, scaler: scaler, bold: bold);
        final size = checkRow(tester, figures, '$locale, $name');
        if (!bold) {
          expect(
            size,
            greaterThanOrEqualTo(plain - 0.01),
            reason: '$locale, $name',
          );
        }
      }
    });
  }

  testWidgets('in bold, "10 semanas" still fits on one line', (tester) async {
    final figures = await pump(tester, const Locale('es'), bold: true);

    final size = checkRow(tester, figures, 'es, bold');
    expect(
      tester.getSize(find.text('10 semanas')).height,
      lessThanOrEqualTo(size * 1.3 + 1),
    );
  });

  final fallbacksMissing = !_fallbacks.every(
    (font) => File(font.$2).existsSync(),
  );
  for (final language in ['en', 'th', 'ja']) {
    testWidgets(
      '$language: the three figures share one baseline',
      skip: language != 'en' && fallbacksMissing,
      (tester) async {
        final figures = await pump(tester, Locale(language));

        double baseline(String figure) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(figure),
          );
          final painter = TextPainter(
            text: paragraph.text,
            textDirection: paragraph.textDirection,
            textScaler: paragraph.textScaler,
            strutStyle: paragraph.strutStyle,
            locale: paragraph.locale,
          )..layout(maxWidth: paragraph.size.width);
          final distance = painter.computeDistanceToActualBaseline(
            TextBaseline.alphabetic,
          );
          painter.dispose();
          return tester.getTopLeft(find.text(figure)).dy + distance;
        }

        final first = baseline(figures.first.$1);
        for (final (figure, _) in figures) {
          expect(baseline(figure), closeTo(first, 0.01), reason: figure);
        }
      },
    );
  }
}
