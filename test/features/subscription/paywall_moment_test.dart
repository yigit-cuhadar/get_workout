import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/paywall.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/subscription/domain/paywall_moment.dart';

void main() {
  test('onboarding once per user; a workout every time', () {
    const seen = {Tip.onboardingPaywall};

    expect(PaywallMoment.onboarding.shownIn(seen), isTrue);
    expect(PaywallMoment.onboarding.shownIn(const {}), isFalse);
    expect(PaywallMoment.workoutDone.tip, isNull);
    expect(PaywallMoment.workoutDone.shownIn(seen), isFalse);
    expect(PaywallMoment.workoutDone.shownIn(null), isNull);
    expect(
      paywallMomentDue(
        entitled: false,
        shown: PaywallMoment.onboarding.shownIn(seen),
      ),
      isFalse,
    );
  });

  test('a workout offers it on the 1st, 4th, 7th and so on', () {
    expect(
      [for (var count = 1; count <= 8; count++) workoutPaywallDue(count)],
      [true, false, false, true, false, false, true, false],
    );
    expect(workoutPaywallDue(null), isFalse);
  });

  test('the offering decides at onboarding and on app open only', () {
    expect(PaywallMoment.onboarding.offeringDecides, isTrue);
    expect(PaywallMoment.appOpen.offeringDecides, isTrue);
    expect(PaywallMoment.workoutDone.offeringDecides, isFalse);
    expect(PaywallMoment.appOpen.tip, isNull);
  });
}
