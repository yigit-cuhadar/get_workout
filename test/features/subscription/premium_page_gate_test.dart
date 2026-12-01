import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:get_workout/features/subscription/presentation/premium_page_gate.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../fake_analytics.dart';

void main() {
  late FakePurchasesRepository store;
  late EntitlementCubit entitlement;
  late GoRouter router;

  setUp(() {
    store = FakePurchasesRepository(
      plans: fakePlans,
      purchaseDelay: Duration.zero,
    );
    entitlement = EntitlementCubit(
      configure: ConfigurePurchases(store),
      watchEntitlement: WatchEntitlement(store),
      identify: IdentifyPurchaser(store),
      reset: ResetPurchaser(store),
      refresh: RefreshEntitlement(store),
      getManagementUrl: GetManagementUrl(store),
      presentCustomerCenter: PresentCustomerCenter(store),
      clock: () => DateTime(9999),
    );
  });

  tearDown(() => entitlement.close());

  Future<void> pump(WidgetTester tester) async {
    router = GoRouter(
      initialLocation: '/gated',
      onEnter: (_, _, _, _) => const Allow(),
      routes: [
        GoRoute(
          path: '/gated',
          builder: (_, _) => const PremiumPageGate(
            feature: PremiumFeature.calculators,
            child: Text('Gated'),
          ),
        ),
        GoRoute(path: Routes.today, builder: (_, _) => const Text('Today')),
        GoRoute(path: '/other', builder: (_, _) => const Text('Other')),
        GoRoute(
          path: Routes.paywall,
          builder: (context, _) => Scaffold(
            body: Column(
              children: [
                const Text('Paywall'),
                TextButton(
                  // The result before the entitlement has caught up.
                  onPressed: () => context.pop(true),
                  child: const Text('Unlocked'),
                ),
                TextButton(
                  onPressed: () => context.pop(false),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: entitlement,
        child: RepositoryProvider.value(
          value: fakeAnalytics(),
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> free(WidgetTester tester) async {
    await tester.runAsync(() => entitlement.identify('u1'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows no paywall while the status is unknown, then one when '
      'it turns free', (tester) async {
    await pump(tester);
    expect(find.text('Gated'), findsOneWidget);
    expect(find.text('Paywall'), findsNothing);

    await free(tester);

    expect(find.text('Paywall'), findsOneWidget);
  });

  testWidgets('a paywall closed without Premium leaves for Today', (
    tester,
  ) async {
    await pump(tester);
    await free(tester);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Gated'), findsNothing);
  });

  testWidgets('a paywall that returns true before the entitlement catches up '
      'stays and asks once', (tester) async {
    await pump(tester);
    await free(tester);

    await tester.tap(find.text('Unlocked'));
    await tester.pumpAndSettle();

    expect(find.text('Gated'), findsOneWidget);
    expect(find.text('Paywall'), findsNothing);
  });

  testWidgets('leaves nothing behind when other navigation took over', (
    tester,
  ) async {
    await pump(tester);
    await free(tester);
    expect(find.text('Paywall'), findsOneWidget);

    router.go('/other');
    await tester.pumpAndSettle();

    expect(find.text('Other'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
  });
}
