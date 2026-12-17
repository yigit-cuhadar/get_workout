import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/stage_samples.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../text_scalers.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr', 'uk',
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

  /// The plan page's week, Monday first, training Monday, Tuesday, Thursday
  /// and Friday, on an iPhone 17's width inside the stage's padding, under
  /// [scaler] and in bold if [bold].
  Future<void> pump(
    WidgetTester tester,
    String restLabel, {
    TextScaler scaler = TextScaler.noScaling,
    bool bold = false,
  }) async {
    tester.view
      ..physicalSize = const Size(1206, 2622)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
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
            child: Column(
              children: [
                StageWeek(
                  weekdays: const [1, 2, 3, 4, 5, 6, 7],
                  training: const {1: 'U1', 2: 'L1', 4: 'U2', 5: 'L2'},
                  restLabel: restLabel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// How much [finder]'s first text is drawn below its own size.
  double scaleOf(WidgetTester tester, Finder finder) {
    final drawn =
        tester.getBottomRight(finder.first).dx -
        tester.getTopLeft(finder.first).dx;
    return drawn / tester.getSize(finder.first).width;
  }

  testWidgets('in every language the rest label keeps at least 0.85 of its '
      'size and the letters stay one size on every tile', (tester) async {
    final small = <String>[];
    for (final locale in AppLocalizations.supportedLocales) {
      if (!_geist.contains(locale.languageCode)) continue;
      final label = (await AppLocalizations.delegate.load(locale)).planWeekRest;
      await pump(tester, label);

      if (scaleOf(tester, find.text(label)) < 0.85) small.add('$locale');
      // Monday trains, Wednesday rests.
      for (final letter in ['M', 'W']) {
        expect(scaleOf(tester, find.text(letter)), 1, reason: '$locale');
      }
    }
    expect(small, isEmpty);
  });

  /// [finder]'s first text drawn inside its tile.
  void expectInTile(WidgetTester tester, Finder finder, String reason) {
    final tile = tester.getRect(
      find.ancestor(of: finder.first, matching: find.byType(Container)).first,
    );
    final drawn = Rect.fromPoints(
      tester.getTopLeft(finder.first),
      tester.getBottomRight(finder.first),
    );
    expect(tile.inflate(0.01).contains(drawn.topLeft), isTrue, reason: reason);
    expect(
      tile.inflate(0.01).contains(drawn.bottomRight),
      isTrue,
      reason: reason,
    );
  }

  for (final (name, scaler, bold) in [
    ('bold text', TextScaler.noScaling, true),
    ('text scale 1.3', const TextScaler.linear(1.3), false),
    ('text scale 2', const TextScaler.linear(2), false),
    ('a non-linear text scale', const NonLinearScaler(), false),
  ]) {
    testWidgets('under $name, in every language the letters are one size on '
        'rest and training tiles and nothing leaves its tile', (tester) async {
      for (final locale in AppLocalizations.supportedLocales) {
        if (!_geist.contains(locale.languageCode)) continue;
        final label = (await AppLocalizations.delegate.load(locale))
            .planWeekRest;
        await pump(tester, label, scaler: scaler, bold: bold);

        final reason = '$locale, $name';
        expect(tester.takeException(), isNull, reason: reason);
        // Monday trains, Wednesday rests.
        expect(
          scaleOf(tester, find.text('M')),
          closeTo(scaleOf(tester, find.text('W')), 0.001),
          reason: reason,
        );
        for (final text in ['M', 'W', 'U1', label]) {
          expectInTile(tester, find.text(text), reason);
        }
      }
    });
  }

  testWidgets('English keeps its rest label at full size', (tester) async {
    await pump(tester, 'Rest');

    expect(scaleOf(tester, find.text('Rest')), 1);
  });
}
