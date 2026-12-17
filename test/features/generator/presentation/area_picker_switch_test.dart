import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/generator/presentation/area_picker.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../text_scalers.dart';

/// Languages whose letters the app's font draws; the others fall back to
/// the system's fonts, which a test does not have.
const _geist = {
  'ca', 'cs', 'da', 'de', 'en', 'es', 'fi', 'fr', 'hr', 'hu', 'id', 'it', //
  'ms', 'nb', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sv', 'tr', 'uk',
};

void main() {
  late Model3D body;

  setUpAll(() async {
    final loader = FontLoader('packages/forge_ui/Geist');
    for (final weight in ['Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        rootBundle.load('packages/forge_ui/fonts/Geist-$weight.ttf'),
      );
    }
    await loader.load();
    body = await Model3D.fromGlb(
      File('assets/models/body_male.glb').readAsBytesSync(),
    );
  });

  /// The generator's areas over the model in [locale], Model chosen, on an
  /// iPhone 17 inside the page's padding, under [scaler] and in bold if
  /// [bold].
  Future<void> pump(
    WidgetTester tester,
    Locale locale, {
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
            child: SizedBox(
              height: 480,
              child: AreaPicker(
                view: AreaView.model,
                onView: (_) {},
                areas: const {
                  FocusArea.chest: {Muscle.pec},
                },
                model: BodyModelReady(body, Sex.male),
                onRetryModel: () {},
                picked: const {},
                max: 2,
                onToggle: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final (name, scaler, bold, whole) in [
    ('', TextScaler.noScaling, false, true),
    (' in bold text', TextScaler.noScaling, true, true),
    (' at text scale 1.3', const TextScaler.linear(1.3), false, false),
    (' at text scale 2', const TextScaler.linear(2), false, false),
    (' at a non-linear text scale', const NonLinearScaler(), false, false),
  ]) {
    testWidgets('in every language Model / List stays clear of Front / '
        'Back${whole ? ' and shows its labels whole' : ''}$name', (
      tester,
    ) async {
      for (final locale in AppLocalizations.supportedLocales) {
        if (!_geist.contains(locale.languageCode)) continue;
        final l10n = await AppLocalizations.delegate.load(locale);
        await pump(tester, locale, scaler: scaler, bold: bold);
        final reason = '$locale$name';

        expect(tester.takeException(), isNull, reason: reason);
        final views = tester.getRect(
          find.byType(ForgeSegmentedControl<AreaView>),
        );
        final sides = tester.getRect(find.byType(ForgeSegmentedControl<bool>));
        expect(
          views.right + Gap.sm,
          lessThanOrEqualTo(sides.left + 0.01),
          reason: reason,
        );
        if (whole) {
          for (final label in [
            l10n.generatorAreasModel,
            l10n.generatorAreasList,
          ]) {
            expect(
              tester
                  .renderObject<RenderParagraph>(find.text(label))
                  .didExceedMaxLines,
              isFalse,
              reason: '$reason: $label',
            );
          }
        }
      }
    });
  }
}
