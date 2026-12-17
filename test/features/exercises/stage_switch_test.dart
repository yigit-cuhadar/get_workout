import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/exercises/presentation/widgets/stage_switch.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The iOS system font Greek falls back to, where this machine has it.
const _greek = '/System/Library/Fonts/SFNS.ttf';

/// iOS's largest size outside the accessibility sizes: 23 pt body text for
/// 17.
const _largest = 23 / 17;

void main() {
  setUpAll(() async {
    final geist = FontLoader('packages/forge_ui/Geist')
      ..addFont(rootBundle.load('packages/forge_ui/fonts/Geist-Medium.ttf'))
      ..addFont(rootBundle.load('packages/forge_ui/fonts/Geist-SemiBold.ttf'));
    await geist.load();
    if (File(_greek).existsSync()) {
      final sf = FontLoader('SFNS')
        ..addFont(
          Future.value(ByteData.sublistView(File(_greek).readAsBytesSync())),
        );
      await sf.load();
    }
  });

  for (final language in ['en', 'de', 'el', 'fi']) {
    testWidgets('$language: at the largest text size the switch cuts no '
        'label on a 375 pt phone', (tester) async {
      if (language == 'el' && !File(_greek).existsSync()) return;
      tester.view
        ..physicalSize = const Size(1125, 2436)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final theme = AppPreset.slate.lightTheme();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.copyWith(
            textTheme: theme.textTheme.apply(fontFamilyFallback: ['SFNS']),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(_largest)),
            child: child!,
          ),
          home: Scaffold(
            // Only the app's texts in the language: the test has no
            // Material texts in it.
            body: Builder(
              builder: (context) => Localizations.override(
                context: context,
                locale: Locale(language),
                delegates: const [AppLocalizations.delegate],
                child: SizedBox(
                  height: 380,
                  child: Stack(
                    children: [StageSwitch(moving: true, onChanged: (_) {})],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final labels = tester.renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(StageSwitch),
          matching: find.byType(RichText),
        ),
      );
      expect(labels, hasLength(2));
      for (final label in labels) {
        expect(
          label.didExceedMaxLines,
          isFalse,
          reason: label.text.toPlainText(),
        );
      }
    });
  }
}
