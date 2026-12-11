import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';
import 'package:get_workout/features/subscription/domain/paywall_benefits.dart';

void main() {
  group('GetPaywallBenefits', () {
    test('reads the arm by its code', () {
      expect(GetPaywallBenefits(() => 'rows')(), PaywallBenefits.rows);
      expect(GetPaywallBenefits(() => 'table')(), PaywallBenefits.table);
    });

    test('an empty or unknown code is rows', () {
      expect(GetPaywallBenefits(() => '')(), PaywallBenefits.rows);
      expect(GetPaywallBenefits(() => 'grid')(), PaywallBenefits.rows);
    });

    test("an override's arm wins until cleared", () {
      final override = PaywallBenefitsOverride()
        ..benefits = PaywallBenefits.table;
      final get = GetPaywallBenefits(() => 'rows', override: override);
      expect(get(), PaywallBenefits.table);
      override.benefits = null;
      expect(get(), PaywallBenefits.rows);
    });
  });

  group('benefitOrder', () {
    const strength = PaywallBenefit.strength;
    const progression = PaywallBenefit.progression;
    const recovery = PaywallBenefit.recovery;

    test('without an obstacle, strength, progression, recovery', () {
      expect(benefitOrder(null), [strength, progression, recovery]);
    });

    test('the benefit answering the obstacle comes first', () {
      expect(benefitOrder(Obstacle.progress), [
        strength,
        progression,
        recovery,
      ]);
      expect(benefitOrder(Obstacle.motivation), [
        strength,
        progression,
        recovery,
      ]);
      expect(benefitOrder(Obstacle.dontKnowWhat), [
        progression,
        strength,
        recovery,
      ]);
      expect(benefitOrder(Obstacle.form), [progression, strength, recovery]);
      expect(benefitOrder(Obstacle.time), [recovery, strength, progression]);
    });
  });
}
