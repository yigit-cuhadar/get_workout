import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_row.dart';
import 'package:get_workout/features/workout/presentation/widgets/step_bar.dart';
import 'package:material_ui/material_ui.dart';

import '../features/programs/fixtures.dart';
import '../features/workout/fixtures.dart' show exercise, lift;
import 'training_world.dart';

/// The workout page typed in at the largest text sizes, in the app's own
/// fonts: what fits over the keyboard goes by the texts' widths.
void main() {
  setUpAll(() async {
    for (final family in ['Geist', 'GeistMono']) {
      final loader = FontLoader('packages/forge_ui/$family');
      for (final weight in ['Regular', 'Medium', 'SemiBold']) {
        loader.addFont(
          rootBundle.load('packages/forge_ui/fonts/$family-$weight.ttf'),
        );
      }
      await loader.load();
    }
  });

  for (final (scale, phone, whole) in [
    (1.95, _large, true),
    (2.8, _large, true),
    (3.12, _large, true),
    // Room for the boxes, not for last time under them.
    (3.12, _small, false),
  ]) {
    testWidgets('the open row stays above the keyboard at ${scale}x text, '
        '${phone.size.width.round()} wide', (tester) async {
      final app = TrainingWorld(exercises: [move('bench'), move('row')]);
      app.local.kept = LocalWorkouts(
        draft: Workout(
          id: 'w',
          startedAt: flowStart,
          name: 'Upper 1',
          exercises: [
            exercise('bench', [
              lift(20, 8, type: SetType.warmup),
              lift(40, 5, type: SetType.warmup, done: false),
              lift(80, 7, done: false),
            ]),
            exercise('row', [lift(60, 10, done: false)]),
          ],
        ),
      );
      await app.start(tester);
      tester.view
        ..physicalSize = phone.size * 3
        ..padding = FakeViewPadding(top: phone.top * 3);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      unawaited(app.router.push(Routes.workout));
      await settle(tester);
      await tester.ensureVisible(openBoxes().first);
      await tester.tap(openBoxes().first);
      await tester.pump();
      tester.view.viewInsets = FakeViewPadding(bottom: phone.keyboard * 3);
      await settle(tester);
      await typeInBox(tester, 0, '24');
      await settle(tester);

      expect(find.byType(StepBar), findsOneWidget);
      final page = tester.getRect(find.byType(CustomScrollView).last);
      final open = find.byWidgetPredicate((w) => w is SetRow && w.open);
      final shown = tester.getRect(whole ? open : openBoxes().first);
      expect(shown.top, greaterThanOrEqualTo(page.top));
      expect(shown.bottom, lessThanOrEqualTo(page.bottom));
      tester.view.viewInsets = FakeViewPadding.zero;
      await app.stop(tester);
    });
  }
}

const _large = (size: Size(402, 874), top: 62.0, keyboard: 336.0);
const _small = (size: Size(375, 667), top: 20.0, keyboard: 216.0);
