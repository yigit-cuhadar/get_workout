import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_remote_config/forge_remote_config.dart';
import 'package:get_workout/features/subscription/domain/paywall_layout.dart';
import 'package:get_workout/features/subscription/domain/paywall_benefits.dart';
import 'package:get_workout/features/subscription/domain/paywall_moment.dart';
import 'package:get_workout/features/subscription/domain/subscription_usecases.dart';
import 'package:get_workout/features/subscription/presentation/premium_paywall_cubit.dart';
import 'package:get_workout/features/subscription/presentation/subscription_text.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';
import 'package:get_workout/l10n/app_localizations_en.dart';
import 'package:mocktail/mocktail.dart';

import 'package:get_workout/features/analytics/domain/analytics.dart';

import '../../fake_trial_reminder.dart';

class MockTelemetry extends Mock implements Telemetry {}

void main() {
  late FakePurchasesRepository store;
  late FakeRemoteConfigRepository config;
  late MockTelemetry telemetry;
  late bool premium;

  setUpAll(() => registerFallbackValue(<String, Object>{}));

  setUp(() {
    config = FakeRemoteConfigRepository(
      SubscriptionModule.remoteConfigDefaults,
    );
    telemetry = MockTelemetry();
    premium = false;
    when(() => telemetry.logEvent(any(), any())).thenAnswer((_) async {});
  });

  PremiumPaywallCubit build(
    List<Plan> plans, {
    PaywallMoment? moment,
    PaywallOpener? opener,
  }) {
    store = FakePurchasesRepository(plans: plans, purchaseDelay: Duration.zero);
    return PremiumPaywallCubit(
      scheduleTrialReminder: noTrialReminder(),
      trialReminderText: testTrialReminderText,
      analytics: Analytics(telemetry),
      getOffering: GetPaywallOffering(store),
      purchasePlan: PurchasePlan(store),
      restorePurchases: RestorePurchases(store),
      getLayout: GetPaywallLayout(readPaywallLayout(config)),
      getBenefits: GetPaywallBenefits(readPaywallBenefits(config)),
      isPremium: () => premium,
      moment: moment,
      opener: opener,
    );
  }

  test('lists and selects the yearly plan first wherever the store lists '
      'it', () async {
    final cubit = build(fakePlans);
    await cubit.load();

    expect(fakePlans.first.period, PlanPeriod.monthly);
    expect(cubit.state.status, PaywallStatus.ready);
    expect(cubit.state.plans.map((plan) => plan.period), [
      PlanPeriod.yearly,
      PlanPeriod.monthly,
    ]);
    expect(cubit.state.selected?.period, PlanPeriod.yearly);
    await cubit.close();
  });

  test('keeps the first plan when there is no yearly one', () async {
    final monthly = fakePlans.first;
    final cubit = build([monthly]);
    await cubit.load();

    expect(cubit.state.selected?.id, monthly.id);
    await cubit.close();
  });

  test('a failed load selects nothing and logs no view but one failed '
      'load, retries included', () async {
    final cubit = build(const [], moment: PaywallMoment.workoutDone);
    await cubit.load();
    await cubit.load();

    expect(cubit.state.status, PaywallStatus.loadFailed);
    expect(cubit.state.selected, isNull);
    verify(
      () => telemetry.logEvent('paywall_load_fail', {'moment': 'workout_done'}),
    ).called(1);
    verifyNever(() => telemetry.logEvent('paywall_view', any()));
    await cubit.close();
  });

  test('a failed load names what opened it; none for a user with '
      'Premium', () async {
    final opened = build(const [], opener: PaywallOpener.accountRow);
    await opened.load();
    verify(
      () => telemetry.logEvent('paywall_load_fail', {
        'moment': 'user',
        'feature': 'account_row',
      }),
    ).called(1);
    await opened.close();

    premium = true;
    final subscriber = build(const []);
    await subscriber.load();
    verifyNever(() => telemetry.logEvent('paywall_load_fail', any()));
    await subscriber.close();
  });

  test('reads the layout once, when created', () async {
    config.values[paywallLayoutKey] = 'b';
    final cubit = build(fakePlans);
    config.values[paywallLayoutKey] = 'a';

    expect(cubit.layout, PaywallLayout.cards);
    await cubit.close();
  });

  test('logs one view with the layout and the benefits, however often it '
      'loads', () async {
    config.values[paywallLayoutKey] = 'b';
    config.values[paywallBenefitsKey] = 'table';
    final cubit = build(fakePlans);
    await cubit.load();
    await cubit.load();

    verify(
      () => telemetry.logEvent('paywall_view', {
        'layout': 'b',
        'benefits': 'table',
        'moment': 'user',
      }),
    ).called(1);
    await cubit.close();
  });

  test("a view names the store's offering", () async {
    final cubit = PremiumPaywallCubit(
      scheduleTrialReminder: noTrialReminder(),
      trialReminderText: testTrialReminderText,
      analytics: Analytics(telemetry),
      getOffering: _NamedOffering(),
      purchasePlan: PurchasePlan(FakePurchasesRepository(plans: fakePlans)),
      restorePurchases: RestorePurchases(
        FakePurchasesRepository(plans: fakePlans),
      ),
      getLayout: GetPaywallLayout(readPaywallLayout(config)),
      getBenefits: GetPaywallBenefits(readPaywallBenefits(config)),
      isPremium: () => false,
    );
    await cubit.load();

    verify(
      () => telemetry.logEvent('paywall_view', {
        'layout': 'b',
        'benefits': 'rows',
        'moment': 'user',
        'offering': 'default',
      }),
    ).called(1);
    await cubit.close();
  });

  test('a view at a moment names it', () async {
    final cubit = build(fakePlans, moment: PaywallMoment.workoutDone);
    await cubit.load();

    verify(
      () => telemetry.logEvent('paywall_view', {
        'layout': 'b',
        'benefits': 'rows',
        'moment': 'workout_done',
      }),
    ).called(1);
    await cubit.close();
  });

  test('a paywall the user opened names what opened it in its '
      'events', () async {
    final cubit = build(
      fakePlans,
      opener: PaywallOpener.lock(PremiumFeature.plates),
    );
    await store.configure();
    await cubit.load();
    store.failure = const PurchaseFailure(PurchaseFailureReason.cancelled);
    await cubit.purchase();
    store.failure = null;
    await cubit.purchase();
    cubit.dismissed();

    for (final (event, parameters) in [
      ('paywall_view', {'layout': 'b', 'benefits': 'rows', 'moment': 'user'}),
      (
        'paywall_purchase_fail',
        {
          'reason': 'cancelled',
          'plan': 'yearly',
          'layout': 'b',
          'benefits': 'rows',
          'moment': 'user',
        },
      ),
      (
        'paywall_purchase',
        {
          'plan': 'yearly',
          'trial': 'true',
          'layout': 'b',
          'benefits': 'rows',
          'moment': 'user',
        },
      ),
      ('paywall_close', {'moment': 'user'}),
    ]) {
      verify(
        () => telemetry.logEvent(event, {...parameters, 'feature': 'plates'}),
      ).called(1);
    }
    await cubit.close();
  });

  test('logs no view for a subscriber', () async {
    premium = true;
    final cubit = build(fakePlans);
    await cubit.load();

    expect(cubit.state.status, PaywallStatus.ready);
    verifyNever(() => telemetry.logEvent('paywall_view', any()));
    await cubit.close();
  });

  test('logs a purchase with its plan and the layout', () async {
    final cubit = build(fakePlans);
    await store.configure();
    await cubit.load();
    await cubit.purchase();

    expect(cubit.state.outcome, PaywallOutcome.purchased);
    verify(
      () => telemetry.logEvent('paywall_purchase', {
        'plan': 'yearly',
        'trial': 'true',
        'layout': 'b',
        'benefits': 'rows',
        'moment': 'user',
      }),
    ).called(1);
    await cubit.close();
  });

  test('a plan bought without a trial is no trial', () async {
    final cubit = build(fakePlans);
    await store.configure();
    await cubit.load();
    cubit.select(cubit.state.plans.firstWhere((plan) => plan.trial == null));
    await cubit.purchase();

    verify(
      () => telemetry.logEvent('paywall_purchase', {
        'plan': 'monthly',
        'trial': 'false',
        'layout': 'b',
        'benefits': 'rows',
        'moment': 'user',
      }),
    ).called(1);
    await cubit.close();
  });

  test('a pending purchase approved while the paywall is open is a '
      'purchase, once', () async {
    final cubit = build(fakePlans);
    await store.configure();
    await cubit.load();
    store.failure = const PurchaseFailure(PurchaseFailureReason.pending);
    await cubit.purchase();
    expect(cubit.state.outcome, PaywallOutcome.pending);
    verifyNever(() => telemetry.logEvent('paywall_purchase', any()));

    cubit
      ..entitlementActivated()
      ..entitlementActivated();

    verify(
      () => telemetry.logEvent('paywall_purchase', {
        'plan': 'yearly',
        'trial': 'true',
        'layout': 'b',
        'benefits': 'rows',
        'moment': 'user',
      }),
    ).called(1);
    await cubit.close();
  });

  test('a trial purchase schedules its reminder; another plan none', () async {
    final reminder = FakeTrialReminder();
    PremiumPaywallCubit reminding() {
      store = FakePurchasesRepository(
        plans: fakePlans,
        purchaseDelay: Duration.zero,
      );
      return PremiumPaywallCubit(
        scheduleTrialReminder: ScheduleTrialReminder(
          reminder,
          FixedNotificationAccess(granted: true),
        ),
        trialReminderText: testTrialReminderText,
        analytics: Analytics(telemetry),
        getOffering: GetPaywallOffering(store),
        purchasePlan: PurchasePlan(store),
        restorePurchases: RestorePurchases(store),
        getLayout: GetPaywallLayout(readPaywallLayout(config)),
        getBenefits: GetPaywallBenefits(readPaywallBenefits(config)),
        isPremium: () => premium,
        now: () => DateTime(2026, 12, 11, 15),
      );
    }

    final cubit = reminding();
    await store.configure();
    await cubit.load();
    expect(cubit.state.selected!.trial, isNotNull);
    await cubit.purchase();
    await pumpEventQueue();
    expect(reminder.scheduled, [
      (
        at: DateTime(2026, 12, 16, 10),
        title: testTrialReminderText().title,
        body: testTrialReminderText().body,
      ),
    ]);
    await cubit.close();

    final monthly = reminding();
    await store.configure();
    await monthly.load();
    final plan = monthly.state.plans.firstWhere((plan) => plan.trial == null);
    monthly.select(plan);
    await monthly.purchase();
    await pumpEventQueue();
    expect(reminder.scheduled, hasLength(1));
    await monthly.close();
  });

  test('logs a restore with whether it found Premium', () async {
    final cubit = build(fakePlans);
    await store.configure();
    await cubit.load();
    await cubit.restore();
    expect(cubit.state.outcome, PaywallOutcome.nothingToRestore);
    verify(() => telemetry.logEvent('restore', {'premium': 'false'})).called(1);
    await cubit.close();
  });

  test('logs the user closing it at its moment, once it was viewed', () async {
    final cubit = build(fakePlans, moment: PaywallMoment.onboarding);
    cubit.dismissed();
    verifyNever(() => telemetry.logEvent('paywall_close', any()));

    await cubit.load();
    cubit.dismissed();

    verify(() => telemetry.logEvent('paywall_close', {'moment': 'onboarding'}))
        .called(1);
    await cubit.close();
  });

  test('a failed load closed is no close', () async {
    final cubit = build(const []);
    await cubit.load();
    cubit.dismissed();

    verifyNever(() => telemetry.logEvent('paywall_close', any()));
    await cubit.close();
  });

  test('a purchase that does not go through is a failed one with its '
      'reason, no purchase', () async {
    final cubit = build(fakePlans);
    await store.configure();
    await cubit.load();
    store.failure = const PurchaseFailure(PurchaseFailureReason.cancelled);
    await cubit.purchase();
    store.failure = const PurchaseFailure(PurchaseFailureReason.pending);
    await cubit.purchase();
    store.failure = const NetworkFailure();
    await cubit.purchase();

    verifyNever(() => telemetry.logEvent('paywall_purchase', any()));
    for (final reason in ['cancelled', 'pending', 'other']) {
      verify(
        () => telemetry.logEvent('paywall_purchase_fail', {
          'reason': reason,
          'plan': 'yearly',
          'layout': 'b',
          'benefits': 'rows',
          'moment': 'user',
        }),
      ).called(1);
    }
    await cubit.close();
  });

  group('closable', () {
    test('always when opened by the user or at the first workout', () async {
      for (final moment in [null, PaywallMoment.workoutDone]) {
        final cubit = build(fakePlans, moment: moment);
        store.metadata = const {dismissibleKey: false};
        expect(cubit.closable, isTrue);
        await cubit.load();
        expect(cubit.closable, isTrue);
        await cubit.close();
      }
    });

    test('at onboarding and on app open, not while loading, then as the '
        'offering says', () async {
      for (final moment in [PaywallMoment.onboarding, PaywallMoment.appOpen]) {
        store.metadata = const {};
        final cubit = build(fakePlans, moment: moment);
        expect(cubit.closable, isFalse);
        await cubit.load();
        expect(cubit.closable, isTrue);

        store.metadata = const {dismissibleKey: false};
        await cubit.load();
        expect(cubit.closable, isFalse);
        await cubit.close();
      }
    });

    test('the hard paywall offers and starts the trial as the soft one '
        'does', () async {
      final soft = build(fakePlans, moment: PaywallMoment.onboarding);
      await soft.load();
      final hard = build(fakePlans, moment: PaywallMoment.onboarding);
      store.metadata = const {dismissibleKey: false};
      await store.configure();
      await hard.load();

      expect(hard.closable, isFalse);
      // The same plans, so the same copy: trial, button and renewal terms.
      expect(hard.state.plans, soft.state.plans);
      expect(hard.state.selected, soft.state.selected);
      final yearly = hard.state.selected!;
      expect(yearly.trial, const OfferPeriod(7, PeriodUnit.day));
      final l10n = AppLocalizationsEn();
      expect(l10n.purchaseButton(yearly), 'Start 7-day free trial');
      expect(
        l10n.purchaseTerms(yearly),
        contains(r'7 days free, then $39.99 per year'),
      );

      await hard.purchase();
      expect(hard.state.outcome, PaywallOutcome.purchased);
      expect((await store.refresh()).valueOrNull?.isInTrial, isTrue);
      await soft.close();
      await hard.close();
    });

    test('at onboarding, when the plans could not be loaded', () async {
      final cubit = build(const [], moment: PaywallMoment.onboarding);
      await cubit.load();

      expect(cubit.state.status, PaywallStatus.loadFailed);
      expect(cubit.closable, isTrue);
      await cubit.close();
    });
  });
}

/// The store's offering, named as RevenueCat names one.
class _NamedOffering implements GetOffering {
  @override
  Future<Result<Offering>> call([NoParams params = const NoParams()]) async =>
      const Ok(Offering(fakePlans, id: 'default'));
}
