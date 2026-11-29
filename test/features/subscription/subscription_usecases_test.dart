import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/subscription/domain/subscription_usecases.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';

void main() {
  group('GetPaywallOffering', () {
    test('puts yearly before monthly, whatever the store\'s order', () async {
      final store = FakePurchasesRepository(plans: fakePlans);

      final offering = (await GetPaywallOffering(store)()).valueOrNull!;

      expect(fakePlans.first.period, PlanPeriod.monthly);
      expect(offering.plans.map((plan) => plan.period), [
        PlanPeriod.yearly,
        PlanPeriod.monthly,
      ]);
    });

    test("keeps the offering's metadata", () async {
      final store = FakePurchasesRepository(plans: fakePlans)
        ..metadata = const {'dismissible': false};

      final offering = (await GetPaywallOffering(store)()).valueOrNull!;

      expect(offering.metadata, {'dismissible': false});
    });

    test('passes a failure through', () async {
      final result = await GetPaywallOffering(
        FakePurchasesRepository(plans: const []),
      )();

      expect(result.isOk, isFalse);
    });
  });

  group('GetTrial on GetPaywallOffering', () {
    test('is the trial of the plan the paywall shows first', () async {
      const monthlyTrial = Plan(
        id: 'premium_monthly',
        period: PlanPeriod.monthly,
        price: r'$4.99',
        priceAmount: 4.99,
        currencyCode: 'USD',
        trial: OfferPeriod(3, PeriodUnit.day),
      );
      final store = FakePurchasesRepository(
        plans: [monthlyTrial, fakePlans.last],
      );

      final trial = await GetTrial(GetPaywallOffering(store))();

      expect(trial.valueOrNull, const OfferPeriod(7, PeriodUnit.day));
    });

    test('is null when no plan has one', () async {
      final store = FakePurchasesRepository(plans: [fakePlans.first]);

      final trial = await GetTrial(GetPaywallOffering(store))();

      expect(trial.isOk, isTrue);
      expect(trial.valueOrNull, isNull);
    });
  });
}
