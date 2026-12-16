import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('packages/forge_ui/Geist')
      ..addFont(rootBundle.load('packages/forge_ui/fonts/Geist-Medium.ttf'));
    await loader.load();
  });

  test("the exercise page's tab labels fit a third of a 375 pt phone in "
      'every language', () async {
    // The tab bar's label style in the Slate preset, inside a tab's padding.
    const style = TextStyle(
      fontFamily: 'packages/forge_ui/Geist',
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
    );
    const room = 375 / 3 - 2 * 16;
    final wide = <String>[];
    for (final locale in AppLocalizations.supportedLocales) {
      if (!_geist.contains(locale.languageCode)) continue;
      final l10n = await AppLocalizations.delegate.load(locale);
      for (final label in [
        l10n.detailExecution,
        l10n.detailDetailsTab,
        l10n.detailPerformanceTab,
      ]) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        if (painter.width > room) wide.add('$locale: $label');
        painter.dispose();
      }
    }
    expect(wide, isEmpty);
  });
}
