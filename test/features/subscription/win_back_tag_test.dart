import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/subscription/presentation/subscription_text.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';
import 'package:get_workout/l10n/app_localizations.dart';

/// Languages whose letters the app's font draws.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr',
};

/// The iOS system font each other language falls back to, where this
/// machine has it (a Mac); elsewhere those languages are not measured.
const _system = {
  'ar': 'SFArabic.ttf',
  'el': 'SFNS.ttf',
  'he': 'SFHebrew.ttf',
  'hi': 'Kohinoor.ttc',
  'ja': 'Hiragino Sans GB.ttc',
  'ko': 'AppleSDGothicNeo.ttc',
  'th': 'ThonburiUI.ttc',
  'uk': 'SFNS.ttf',
  'vi': 'SFNS.ttf',
  'zh': 'Hiragino Sans GB.ttc',
};

const _fonts = '/System/Library/Fonts';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final geist = FontLoader('packages/forge_ui/Geist')
      ..addFont(rootBundle.load('packages/forge_ui/fonts/Geist-SemiBold.ttf'));
    await geist.load();
    for (final file in _system.values.toSet()) {
      final path = '$_fonts/$file';
      if (!File(path).existsSync()) continue;
      final loader = FontLoader(file)
        ..addFont(
          Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
        );
      await loader.load();
    }
  });

  test('the win-back tag fits one line of a 375 pt paywall card in every '
      'language', () async {
    // Two cards side by side between the page's margins; a chosen card's
    // 2 pt border and padding, then the tag's own padding.
    const card = (375 - 2 * Gap.md - Gap.sm) / 2;
    const room = card - 2 * 2 - 2 * (Gap.sm + Gap.xs) - 2 * Gap.sm;
    final wide = <String>[];
    // The fake store's yearly plan carries a win-back offer.
    final lapsed = fakePlans.firstWhere(
      (plan) => plan.period == PlanPeriod.yearly,
    );
    var measured = 0;
    for (final locale in AppLocalizations.supportedLocales) {
      final code = locale.languageCode;
      final String family;
      if (_geist.contains(code)) {
        family = 'packages/forge_ui/Geist';
      } else if (File('$_fonts/${_system[code]}').existsSync()) {
        family = _system[code]!;
      } else {
        continue;
      }
      final l10n = await AppLocalizations.delegate.load(locale);
      final tag = l10n.paywallPlan(lapsed, PaywallLayout.cards).offer!;
      // The tag's style: labelSmall at 600.
      final painter = TextPainter(
        text: TextSpan(
          text: tag,
          style: TextStyle(
            fontFamily: family,
            fontSize: 11,
            height: 14 / 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      measured++;
      if (painter.width > room) {
        wide.add('$locale: $tag ${painter.width}');
      }
      painter.dispose();
    }
    expect(measured, greaterThanOrEqualTo(_geist.length));
    expect(wide, isEmpty);
  });
}
