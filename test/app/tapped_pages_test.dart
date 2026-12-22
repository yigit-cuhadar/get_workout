import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/tapped_pages.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:get_workout/features/subscription/domain/paywall_moment.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late GoRouter router;
  late TappedPages taps;
  late String? user;

  /// The app's pages a tap meets, started on [initial].
  Future<void> launch(
    WidgetTester tester, {
    String initial = Routes.today,
  }) async {
    router = GoRouter(
      initialLocation: initial,
      routes: [
        for (final path in [
          Routes.onboarding,
          Routes.afterOnboarding,
          Routes.today,
          Routes.programs,
          Routes.workout,
          Routes.paywall,
        ])
          GoRoute(path: path, builder: (_, _) => Text(path)),
      ],
    );
    addTearDown(router.dispose);
    user = 'u1';
    taps = TappedPages(router, userId: () => user);
    addTearDown(taps.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  Future<void> push(WidgetTester tester, String location) async {
    unawaited(router.push(location));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Destination? to) async {
    taps.open((_) => to);
    await tester.pumpAndSettle();
  }

  List<String> open() =>
      openLocations(router.routerDelegate.currentConfiguration);

  const workout = (to: Routes.workout, push: true);
  const programs = (to: Routes.programs, push: false);

  testWidgets('a tap opens its page at once, pushed or gone to', (
    tester,
  ) async {
    await launch(tester);

    await tap(tester, workout);
    expect(open(), [Routes.today, Routes.workout]);

    await tap(tester, null);
    expect(open(), [Routes.today, Routes.workout]);

    await tap(tester, programs);
    expect(open(), [Routes.programs]);
  });

  testWidgets('a tap waits until the app is past its start', (tester) async {
    await launch(tester, initial: Routes.onboarding);
    await tap(tester, workout);
    expect(open(), [Routes.onboarding]);

    router.go(Routes.today);
    await tester.pumpAndSettle();
    expect(open(), [Routes.today, Routes.workout]);
  });

  for (final moment in [PaywallMoment.appOpen, PaywallMoment.onboarding]) {
    testWidgets('a tap waits for the ${moment.name} paywall to close, the last '
        'one only and once', (tester) async {
      await launch(tester);
      await push(tester, Routes.paywallAt(moment));

      await tap(tester, programs);
      await tap(tester, workout);
      expect(open(), [Routes.today, Routes.paywall]);

      router.pop(true);
      await tester.pumpAndSettle();
      expect(open(), [Routes.today, Routes.workout]);

      router.pop();
      await tester.pumpAndSettle();
      expect(open(), [Routes.today]);
    });
  }

  testWidgets('a tap that stays on the pages under the paywall is not held', (
    tester,
  ) async {
    await launch(tester);
    await push(tester, Routes.paywallAt(PaywallMoment.appOpen));

    // An announcement of the paywall, as announcementDestination leads.
    taps.open(
      (open) =>
          announcementDestination(Routes.paywall, router.configuration, open),
    );
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(open(), [Routes.today]);
  });

  testWidgets('a held tap is dropped when the user changes', (tester) async {
    await launch(tester);
    await push(tester, Routes.paywallAt(PaywallMoment.appOpen));
    await tap(tester, workout);

    user = 'u2';
    router.pop();
    await tester.pumpAndSettle();
    expect(open(), [Routes.today]);
  });

  testWidgets('a tap from before the user was known opens for them', (
    tester,
  ) async {
    await launch(tester, initial: Routes.onboarding);
    user = null;
    await tap(tester, workout);

    user = 'u1';
    router.go(Routes.today);
    await tester.pumpAndSettle();
    expect(open(), [Routes.today, Routes.workout]);
  });

  testWidgets('a tap held by the onboarding paywall waits for the page under '
      'it too', (tester) async {
    await launch(tester, initial: Routes.afterOnboarding);
    await push(tester, Routes.paywallAt(PaywallMoment.onboarding));
    await tap(tester, workout);

    router.pop();
    await tester.pumpAndSettle();
    expect(open(), [Routes.afterOnboarding]);

    router.go(Routes.today);
    await tester.pumpAndSettle();
    expect(open(), [Routes.today, Routes.workout]);
  });

  for (final location in [
    Routes.paywallFor(PaywallOpener.premiumCard),
    Routes.paywallAt(PaywallMoment.workoutDone),
  ]) {
    testWidgets('a tap does not wait for $location, always closable', (
      tester,
    ) async {
      await launch(tester);
      await push(tester, location);

      await tap(tester, programs);
      expect(open(), [Routes.programs]);
    });
  }
}
