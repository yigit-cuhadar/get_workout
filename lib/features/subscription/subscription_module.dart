import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_remote_config/forge_remote_config.dart';
import 'package:get_it/get_it.dart';

import '../analytics/domain/analytics.dart';
import '../programs/domain/premium_status.dart' as programs;
import '../settings/presentation/app_language.dart';
import '../settings/presentation/settings_cubit.dart';
import 'data/device_trial_reminder.dart';
import 'domain/paywall_benefits.dart';
import 'domain/paywall_layout.dart';
import 'domain/paywall_moment.dart';
import 'domain/subscription_usecases.dart';
import 'domain/trial.dart';
import 'presentation/fake_store_controls.dart';
import 'presentation/premium.dart';
import 'presentation/premium_paywall_cubit.dart';
import 'presentation/purchaser_session.dart';
import 'presentation/trial_reminder_session.dart';

/// The RevenueCat entitlement every Premium product is attached to.
const premiumEntitlementId = 'premium';

/// RevenueCat when this platform's public SDK key is passed with
/// `--dart-define=REVENUECAT_IOS_KEY=appl_…` / `REVENUECAT_ANDROID_KEY=goog_…`;
/// otherwise the fake in debug and profile builds, and an unavailable store
/// in release builds.
PurchasesBackend purchasesBackend({
  required TargetPlatform platform,
  required bool release,
  String iosKey = const String.fromEnvironment('REVENUECAT_IOS_KEY'),
  String androidKey = const String.fromEnvironment('REVENUECAT_ANDROID_KEY'),
}) {
  final key = platform == TargetPlatform.android ? androidKey : iosKey;
  if (key.isNotEmpty) {
    return RevenueCatBackend(appleApiKey: iosKey, googleApiKey: androidKey);
  }
  return release ? const UnavailableBackend() : const FakeBackend(fakePlans);
}

/// Reads the paywall layout's code from [config], for [GetPaywallLayout].
String Function() readPaywallLayout(RemoteConfigRepository config) =>
    () => config.getString(paywallLayoutKey);

/// Reads the paywall benefits' code from [config], for
/// [GetPaywallBenefits].
String Function() readPaywallBenefits(RemoteConfigRepository config) =>
    () => config.getString(paywallBenefitsKey);

/// The fake store's plans, as SPEC's monetization decision describes them,
/// each with the App Store's win-back offer of a free month.
const fakePlans = [
  Plan(
    id: 'premium_monthly',
    period: PlanPeriod.monthly,
    price: r'$7.99',
    priceAmount: 7.99,
    currencyCode: 'USD',
    winBack: _freeMonth,
  ),
  Plan(
    id: 'premium_yearly',
    period: PlanPeriod.yearly,
    price: r'$39.99',
    priceAmount: 39.99,
    currencyCode: 'USD',
    trial: OfferPeriod(7, PeriodUnit.day),
    winBack: _freeMonth,
  ),
];

const _freeMonth = WinBackOffer.free(
  'winback_1m_free',
  OfferPeriod(1, PeriodUnit.month),
);

/// Registers purchases on [backend], the session that
/// keeps the store's user in step with the signed-in user, the paywall and
/// the trial reminder. Needs `AuthModule`, `AnalyticsModule`,
/// `SettingsModule`, `NotificationsModule` and a `RemoteConfigRepository`
/// with [remoteConfigDefaults].
class SubscriptionModule implements FeatureModule {
  const SubscriptionModule({
    required this.backend,
    required this.pastOnboarding,
  });

  final PurchasesBackend backend;

  /// Whether a user is past onboarding, once known: the install's ad
  /// attribution is looked up only before (the profile feature's).
  final Future<bool> Function(GetIt sl, String uid) pastOnboarding;

  /// The Remote Config keys this feature reads, with their defaults.
  static const remoteConfigDefaults = <String, Object>{
    paywallLayoutKey: paywallLayoutDefault,
    paywallBenefitsKey: paywallBenefitsDefault,
  };

  /// The fake store's controls, with the paywall layout's and benefits',
  /// in a debug build running on the fake.
  static Widget? debugControls(GetIt sl) =>
      kDebugMode && sl.isRegistered<FakePurchasesRepository>()
      ? FakeStoreControls(sl(), paywallLayout: sl(), paywallBenefits: sl())
      : null;

  /// The programs feature's premium status: the entitlement's.
  static programs.PremiumStatus premiumStatus(GetIt sl) =>
      EntitlementPremium(sl());

  /// The programs feature's premium action: the paywall, for a premium
  /// program; whether the user has Premium afterwards.
  static Future<bool> showPaywall(BuildContext context) =>
      context.unlockPremium(PremiumFeature.premiumProgram);

  /// The paywall for a free user who met the program limit; whether the
  /// user has Premium afterwards.
  static Future<bool> showProgramLimitPaywall(BuildContext context) =>
      context.unlockPremium(PremiumFeature.programLimit);

  /// The paywall for a free user's tap on the muscles locked beyond the
  /// three busiest; whether the user has Premium afterwards.
  static Future<bool> showMuscleVolumePaywall(BuildContext context) =>
      context.unlockPremium(PremiumFeature.muscleVolume);

  @override
  void register(GetIt sl) {
    // Customer Center is set up in RevenueCat's dashboard (`spec/subscription-and-paywall.md` › Manage subscription).
    PurchasesModule(
      entitlementId: premiumEntitlementId,
      backend: backend,
      customerCenter: true,
    ).register(sl);
    sl
      ..registerLazySingleton(
        () => PurchaserSession(
          watchAuthUser: sl(),
          entitlement: sl(),
          recordAdAttribution: sl(),
          pastOnboarding: (uid) => pastOnboarding(sl, uid),
          analytics: sl(),
        ),
        dispose: (session) => session.cancel(),
      )
      ..registerFactory(
        () => GetPaywallLayout(
          readPaywallLayout(sl()),
          override: kDebugMode ? sl<PaywallLayoutOverride>() : null,
        ),
      )
      ..registerFactory(
        () => GetPaywallBenefits(
          readPaywallBenefits(sl()),
          override: kDebugMode ? sl<PaywallBenefitsOverride>() : null,
        ),
      )
      ..registerFactory(() => GetPaywallOffering(sl()))
      ..registerFactory(() => GetTrial(sl<GetPaywallOffering>()))
      ..registerFactory(() => GetOfferingHard(sl<GetPaywallOffering>()))
      ..registerFactory(() => TrialCubit(sl()))
      ..registerLazySingleton<TrialReminder>(
        () => DeviceTrialReminder(sl.getAsync<Notifications>()),
      )
      ..registerFactory(() => ScheduleTrialReminder(sl(), sl()))
      ..registerFactory(() => CancelTrialReminder(sl()))
      ..registerLazySingleton(
        () => TrialReminderSession(entitlement: sl(), cancel: sl()),
        dispose: (session) => session.cancel(),
      )
      ..registerFactoryParam<
        PremiumPaywallCubit,
        PaywallMoment?,
        PaywallOpener?
      >(
        (moment, opener) => PremiumPaywallCubit(
          getOffering: sl<GetPaywallOffering>(),
          purchasePlan: sl(),
          restorePurchases: sl(),
          getLayout: sl(),
          getBenefits: sl(),
          analytics: sl(),
          isPremium: () => sl<EntitlementCubit>().isActive,
          scheduleTrialReminder: sl(),
          trialReminderText: () {
            final l10n = localizationsIn(
              sl<SettingsCubit>().state.settings.language,
            );
            return (
              title: l10n.trialReminderTitle(trialReminderLead),
              body: defaultTargetPlatform == TargetPlatform.iOS
                  ? l10n.trialReminderBodyApple
                  : l10n.trialReminderBodyGoogle,
            );
          },
          moment: moment,
          opener: opener,
        ),
      );
    if (kDebugMode) {
      sl
        ..registerLazySingleton(PaywallLayoutOverride.new)
        ..registerLazySingleton(PaywallBenefitsOverride.new);
    }
  }
}
