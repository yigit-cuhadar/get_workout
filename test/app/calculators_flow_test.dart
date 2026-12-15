import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/features/calculators/presentation/bar_plates_page.dart';
import 'package:get_workout/features/calculators/presentation/body_fat_page.dart';
import 'package:get_workout/features/calculators/presentation/calculators_page.dart';
import 'package:get_workout/features/calculators/presentation/calories_page.dart';
import 'package:get_workout/features/subscription/presentation/paywall_page.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';
import 'package:get_workout/features/today/presentation/today_page.dart';

import 'flow_harness.dart';

void main() {
  late FlowApp app;

  setUpAll(registerFlowFallbacks);
  setUp(() => app = FlowApp());
  tearDown(() => app.dispose());

  Future<void> tapText(WidgetTester tester, String text) =>
      app.tapText(tester, text);

  /// Makes the signed-in guest a free user, or a Premium one.
  Future<void> identify(WidgetTester tester, {bool premium = false}) async {
    await app.entitlement.identify(guest.id);
    if (premium) {
      await tester.runAsync(() => app.store.purchase(fakePlans.first));
    }
    await tester.pumpAndSettle();
  }

  /// The number sheet's field, which shows the unit inside its box.
  final field = find.byType(ForgeTextField);

  /// Types [value] into the row [title]'s number sheet and saves it.
  Future<void> enter(WidgetTester tester, String title, String value) async {
    await tapText(tester, title);
    await tester.enterText(
      find.descendant(of: field, matching: find.byType(EditableText)),
      value,
    );
    await tapText(tester, 'Save');
  }

  testWidgets('Calories fills in row by row; the result replaces the missing '
      'card, which a cleared input brings back', (tester) async {
    await app.startAs(tester, guest);
    await identify(tester, premium: true);
    await app.tapTab(tester, 'Today');
    await tapText(tester, 'Calculators');
    await tapText(tester, 'Calories');
    expect(find.byType(CaloriesPage), findsOneWidget);
    expect(
      find.text(
        'Add your sex, age, height, weight and activity to see the result.',
      ),
      findsOneWidget,
    );

    // The sheet is titled by the row and has the unit inside the box.
    await tapText(tester, 'Weight');
    expect(find.text('Weight'), findsNWidgets(3));
    expect(
      find.descendant(of: field, matching: find.text('kg')),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(of: field, matching: find.byType(EditableText)),
      '80',
    );
    await tapText(tester, 'Save');
    expect(field, findsNothing);
    expect(find.text('80 kg'), findsOneWidget);
    expect(
      find.text('Add your sex, age, height and activity to see the result.'),
      findsOneWidget,
    );

    await tapText(tester, 'Sex');
    await tapText(tester, 'Female');
    await enter(tester, 'Age', '30');
    await tapText(tester, 'Height');
    expect(
      find.descendant(of: field, matching: find.text('cm')),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(of: field, matching: find.byType(EditableText)),
      '170',
    );
    await tapText(tester, 'Save');
    await tapText(tester, 'Activity');
    await tapText(tester, 'Moderate · 3–5 days');

    expect(find.text('170 cm'), findsOneWidget);
    expect(find.textContaining('to see the result'), findsNothing);
    expect(find.text('Daily energy need'), findsOneWidget);
    expect(find.text('Keep weight'), findsOneWidget);
    final estimate = find.textContaining('kcal');
    expect(estimate, findsWidgets);
    final before = tester.widget<Text>(estimate.first).data;

    // A new weight updates the result.
    await enter(tester, 'Weight', '90');
    expect(find.text('90 kg'), findsOneWidget);
    expect(tester.widget<Text>(estimate.first).data, isNot(before));

    // Cleared, the age is missing again.
    await tapText(tester, 'Age');
    await tapText(tester, 'Clear');
    expect(find.text('Add your age to see the result.'), findsOneWidget);
    expect(find.text('Keep weight'), findsNothing);
  });
  group('for a free user', () {
    Future<void> openToday(WidgetTester tester) async {
      await app.startAs(tester, guest);
      await identify(tester);
      await app.tapTab(tester, 'Today');
    }

    testWidgets('Today tags the calculators Premium and opens the paywall', (
      tester,
    ) async {
      await openToday(tester);
      expect(find.widgetWithText(ForgeTag, 'Premium'), findsOneWidget);

      await tapText(tester, 'Calculators');
      expect(find.byType(PaywallPage), findsOneWidget);
      expect(find.byType(CalculatorsPage), findsNothing);

      app.router.pop(false);
      await tester.pumpAndSettle();
      expect(find.byType(PaywallPage), findsNothing);
      expect(find.byType(CalculatorsPage), findsNothing);
      expect(find.byType(TodayPage), findsOneWidget);
    });

    testWidgets('buying on that paywall opens the calculators', (tester) async {
      await openToday(tester);
      await tapText(tester, 'Calculators');

      await tapText(tester, 'Start 7-day free trial');

      expect(find.byType(PaywallPage), findsNothing);
      expect(find.byType(CalculatorsPage), findsOneWidget);
    });

    testWidgets('a link to a calculator shows the paywall over it and leaves '
        'unless it is unlocked', (tester) async {
      await openToday(tester);

      app.router.go(Routes.bodyFat);
      await tester.pumpAndSettle();
      expect(find.byType(PaywallPage), findsOneWidget);

      app.router.pop(false);
      await tester.pumpAndSettle();
      expect(find.byType(PaywallPage), findsNothing);
      expect(find.byType(BodyFatPage), findsNothing);
      expect(find.byType(CalculatorsPage), findsNothing);
      expect(find.byType(TodayPage), findsOneWidget);

      app.router.go(Routes.bodyFat);
      await tester.pumpAndSettle();
      await tapText(tester, 'Start 7-day free trial');
      expect(find.byType(PaywallPage), findsNothing);
      expect(find.byType(BodyFatPage), findsOneWidget);
    });

    testWidgets('a link to the calculators page is gated too', (tester) async {
      await openToday(tester);

      app.router.go(Routes.calculators);
      await tester.pumpAndSettle();
      expect(find.byType(PaywallPage), findsOneWidget);

      app.router.pop(false);
      await tester.pumpAndSettle();
      expect(find.byType(CalculatorsPage), findsNothing);
    });

    testWidgets('Bar and plates in Profile stays free', (tester) async {
      await openToday(tester);

      app.router.go(Routes.barPlates);
      await tester.pumpAndSettle();

      expect(find.byType(BarPlatesPage), findsOneWidget);
      expect(find.byType(PaywallPage), findsNothing);
    });
  });

  testWidgets('a link to a calculator opens it for Premium', (tester) async {
    await app.startAs(tester, guest);
    await identify(tester, premium: true);

    app.router.go(Routes.bodyFat);
    await tester.pumpAndSettle();

    expect(find.byType(BodyFatPage), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);
  });
}
