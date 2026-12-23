import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/progression_card.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the weight step shows whole at the largest text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.12;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppPreset.slate.lightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProgressionSuggestion(
              title: 'Today',
              reason: 'Every set reached 8 reps.',
              stepLabel: '+2.5 kg',
              onStep: () {},
              onUse: () {},
              onNotToday: () {},
            ),
          ),
        ),
      ),
    );
    final label = tester.renderObject<RenderParagraph>(find.text('+2.5 kg'));
    expect(
      label.size.height,
      label.getMaxIntrinsicHeight(label.size.width),
      reason: 'as high as its text needs',
    );
  });
}
