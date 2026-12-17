import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/stage_samples.dart';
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
    for (final weight in ['Regular', 'SemiBold']) {
      loader.addFont(
        rootBundle.load('packages/forge_ui/fonts/Geist-$weight.ttf'),
      );
    }
    await loader.load();
  });

  /// The plan page's week, Monday first, training Monday, Tuesday, Thursday
  /// and Friday, on an iPhone 17's width inside the stage's padding.
  Future<void> pump(WidgetTester tester, String restLabel) async {
    tester.view
      ..physicalSize = const Size(1206, 2622)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppPreset.slate.lightTheme(),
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

  testWidgets('English keeps its rest label at full size', (tester) async {
    await pump(tester, 'Rest');

    expect(scaleOf(tester, find.text('Rest')), 1);
  });
}
