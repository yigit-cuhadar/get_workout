import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/volume_band.dart';
import 'package:get_workout/features/exercises/domain/muscle_volume.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

import '../../component_harness.dart';

void main() {
  final band = AppPreset.shipped.lightTheme().extension<GwColors>()!;

  Future<BandBar> show(
    WidgetTester tester,
    double main, {
    double assisting = 0,
  }) async {
    await pumpComponent(
      tester,
      VolumeBand(
        muscle: Muscle.pec,
        sets: MuscleSets(main: main, assisting: assisting),
        scale: 25,
      ),
    );
    return tester.widget<BandBar>(find.byType(BandBar));
  }

  /// The colour the bar is filled with.
  Color fill(WidgetTester tester) =>
      (tester
                  .widgetList<DecoratedBox>(
                    find.descendant(
                      of: find.byType(BandBar),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .last
                  .decoration
              as BoxDecoration)
          .color!;

  testWidgets('names the muscle and its sets', (tester) async {
    await show(tester, 14);

    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('14 sets'), findsOneWidget);
  });

  testWidgets('a muscle without sets is muted', (tester) async {
    expect((await show(tester, 0)).muted, isTrue);
    expect((await show(tester, 4)).muted, isFalse);
  });

  testWidgets('ticks at 10 and 20 on the scale', (tester) async {
    final bar = await show(tester, 14);

    expect(bar.value, 14 / 25);
    expect(bar.low, 10 / 25);
    expect(bar.high, 20 / 25);
  });

  testWidgets('fills in the band roles, both ends inside', (tester) async {
    for (final (sets, color) in [
      (8.0, band.bandBelow),
      (10.0, band.bandIn),
      (20.0, band.bandIn),
      (22.0, band.bandOver),
    ]) {
      await show(tester, sets);
      expect(fill(tester), color, reason: '$sets sets');
    }
  });

  testWidgets('assisting sets: two tones, the total as the length, a label', (
    tester,
  ) async {
    // 3 main and 8 assisting sets count 7: Triceps in the studio.
    final bar = await show(tester, 3, assisting: 8);

    expect(find.text('7 sets · 3 main + 8 assisting (½)'), findsOneWidget);
    expect(bar.value, 7 / 25);
    expect(bar.solid, 3 / 25);
    expect(fill(tester), band.bandBelow);
  });

  testWidgets('without assisting sets: one tone, the plain label', (
    tester,
  ) async {
    final bar = await show(tester, 6);

    expect(find.text('6 sets'), findsOneWidget);
    expect(bar.solid, isNull);
  });

  testWidgets('the band follows the counted total, not the main sets', (
    tester,
  ) async {
    // 8 main sets are under the band; with 6 assisting (3 counted) it is in.
    await show(tester, 8, assisting: 6);

    expect(fill(tester), band.bandIn);
  });

  testWidgets('the key names the two tones', (tester) async {
    await pumpComponent(tester, const SetsKey());

    expect(find.text('Main'), findsOneWidget);
    expect(find.text('Assisting, counted half'), findsOneWidget);
  });
}
