import 'package:flutter_test/flutter_test.dart';
import 'package:forge_notifications/forge_notifications.dart'
    show NotificationAccessRepository;
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_it/get_it.dart';
import 'package:forge_remote_config/forge_remote_config.dart';
import 'package:get_workout/features/subscription/domain/paywall_layout.dart';
import 'package:get_workout/features/subscription/domain/trial.dart';
import 'package:get_workout/features/subscription/presentation/premium_paywall_cubit.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';

import '../../fake_analytics.dart';
import '../../fake_trial_reminder.dart';

void main() {
  late GetIt sl;

  setUp(() => sl = GetIt.asNewInstance());

  tearDown(() => sl.reset());

  test('the unavailable backend never registers the fake', () async {
    const SubscriptionModule(
      backend: UnavailableBackend(),
      pastOnboarding: _past,
    ).register(sl);

    expect(sl.isRegistered<FakePurchasesRepository>(), isFalse);
    expect(SubscriptionModule.debugControls(sl), isNull);

    final entitlement = sl<EntitlementCubit>();
    expect((await entitlement.identify('u1')).isOk, isTrue);
    expect(entitlement.state, const EntitlementInactive());
    await entitlement.close();
  });

  test('the fake backend registers the fake and its debug controls', () async {
    const SubscriptionModule(
      backend: FakeBackend(fakePlans),
      pastOnboarding: _past,
    ).register(sl);
    await _storeInMemory(sl);

    expect(sl<PurchasesRepository>(), isA<FakePurchasesRepository>());
    expect(SubscriptionModule.debugControls(sl), isNotNull);
  });

  test('the paywall reads its layout from Remote Config; a debug build '
      'overrides it', () async {
    const RemoteConfigModule(
      defaults: SubscriptionModule.remoteConfigDefaults,
      backend: FakeRemoteConfigBackend(),
    ).register(sl);
    sl.registerSingleton(fakeAnalytics());
    const SubscriptionModule(
      backend: FakeBackend(fakePlans),
      pastOnboarding: _past,
    ).register(sl);
    await _storeInMemory(sl);
    await sl.unregister<TrialReminder>();
    sl
      ..registerSingleton<TrialReminder>(FakeTrialReminder())
      ..registerSingleton<NotificationAccessRepository>(
        FixedNotificationAccess(),
      );

    Future<PaywallLayout> layout() async {
      final cubit = sl<PremiumPaywallCubit>();
      await cubit.close();
      return cubit.layout;
    }

    expect(await layout(), PaywallLayout.cards);
    sl<FakeRemoteConfigRepository>().values[paywallLayoutKey] = 'a';
    expect(await layout(), PaywallLayout.list);
    // Tests run as a debug build.
    sl<PaywallLayoutOverride>().layout = PaywallLayout.single;
    expect(await layout(), PaywallLayout.single);
  });
}

Future<bool> _past(GetIt sl, String uid) async => true;

/// The fake store without the device's preferences, which tests lack.
Future<void> _storeInMemory(GetIt sl) async {
  await sl.unregister<FakePurchasesRepository>();
  sl.registerLazySingleton(() => FakePurchasesRepository(plans: fakePlans));
}
