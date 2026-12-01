import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart' show VoidCallback;
import 'package:get_workout/core/widgets/program_volume_card.dart';
import 'package:get_workout/core/widgets/volume_band.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

import '../../component_harness.dart';

void main() {
  var taps = 0;

  Future<void> show(WidgetTester tester) => pumpComponent(
    tester,
    ProgramVolumeCard(
      sets: const {
        Muscle.pec: 14,
        Muscle.lat: 12,
        Muscle.frontDelt: 22,
        Muscle.triceps: 12,
        Muscle.biceps: 6,
        Muscle.calf: 0,
      },
      total: 96,
      basis: 'By your training days · Upper ×2, Lower ×2',
      onTap: () => taps++,
    ),
  );

  testWidgets('the title, the total in sets and the basis', (tester) async {
    await show(tester);

    expect(find.text('Weekly sets in this program'), findsOneWidget);
    expect(find.text('96 sets'), findsOneWidget);
    expect(
      find.text('By your training days · Upper ×2, Lower ×2'),
      findsOneWidget,
    );
  });

  testWidgets('the busiest major muscles as bands, in body order', (
    tester,
  ) async {
    await show(tester);

    final bands = tester.widgetList<VolumeBand>(find.byType(VolumeBand));
    expect(
      [for (final band in bands) band.muscle],
      // Triceps and biceps are small muscles: the full list has them.
      [Muscle.pec, Muscle.lat, Muscle.frontDelt],
    );
    expect({for (final band in bands) band.scale}, {25});
  });

  testWidgets('full-width bars, no body model', (tester) async {
    await show(tester);

    // The card's width less its 14px padding on each side.
    expect(
      tester.getSize(find.byType(VolumeBand).first).width,
      tester.getSize(find.byType(ProgramVolumeCard)).width - 28,
    );
  });

  testWidgets('a tap opens the full list', (tester) async {
    taps = 0;
    await show(tester);

    await tester.tap(find.text('Weekly sets in this program'));

    expect(taps, 1);
  });

  group('for a free user', () {
    Future<void> showFree(
      WidgetTester tester,
      Map<Muscle, double> sets, {
      required VoidCallback onUnlock,
    }) => pumpComponent(
      tester,
      ProgramVolumeCard(
        sets: sets,
        total: 60,
        basis: 'Each day once a week',
        onTap: () => taps++,
        onUnlock: onUnlock,
      ),
    );

    testWidgets('the busiest three stay open, the rest are locked', (
      tester,
    ) async {
      var unlocks = 0;
      taps = 0;
      await showFree(tester, const {
        Muscle.pec: 12,
        Muscle.lat: 10,
        Muscle.frontDelt: 6,
        Muscle.quads: 9,
        Muscle.glute: 6,
      }, onUnlock: () => unlocks++);

      final locked = find.ancestor(
        of: find.byType(VolumeBand),
        matching: find.byType(LockedContent),
      );
      expect(locked, findsNWidgets(2));
      expect(
        tester
            .widgetList<VolumeBand>(find.byType(VolumeBand))
            .where(
              (band) => find
                  .ancestor(
                    of: find.byWidget(band),
                    matching: find.byType(LockedContent),
                  )
                  .evaluate()
                  .isEmpty,
            )
            .map((band) => band.muscle),
        [Muscle.pec, Muscle.lat, Muscle.quads],
      );
      expect(find.text('Every muscle\'s sets'), findsOneWidget);

      await tester.tap(find.text('Get Premium'));
      expect(unlocks, 1);
      expect(taps, 0);
    });

    testWidgets('the open three are the program\'s, not the card\'s', (
      tester,
    ) async {
      await showFree(tester, const {
        Muscle.pec: 14,
        Muscle.triceps: 13,
        Muscle.biceps: 13,
        Muscle.lat: 12,
        Muscle.frontDelt: 10,
        Muscle.quads: 8,
      }, onUnlock: () {});

      // Triceps and biceps are open in the full list but not on the card.
      final open = tester
          .widgetList<VolumeBand>(find.byType(VolumeBand))
          .where(
            (band) => find
                .ancestor(
                  of: find.byWidget(band),
                  matching: find.byType(LockedContent),
                )
                .evaluate()
                .isEmpty,
          )
          .map((band) => band.muscle);
      expect(open, [Muscle.pec]);
      expect(
        tester
            .widgetList<VolumeBand>(
              find.descendant(
                of: find.byType(LockedContent),
                matching: find.byType(VolumeBand),
              ),
            )
            .map((band) => band.muscle),
        [Muscle.lat, Muscle.frontDelt, Muscle.quads],
      );
    });

    testWidgets('fewer than four muscles lock nothing', (tester) async {
      await showFree(tester, const {
        Muscle.pec: 12,
        Muscle.lat: 10,
        Muscle.quads: 9,
      }, onUnlock: () {});

      expect(find.byType(LockedContent), findsNothing);
    });
  });
}
