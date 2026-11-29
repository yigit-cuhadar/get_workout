import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/subscription/domain/paywall_moment.dart';

void main() {
  test('onboarding once per user; a workout every time', () {
    bool due(PaywallMoment moment) => paywallMomentDue(
      moment.tip,
      entitled: false,
      seen: {Tip.onboardingPaywall},
    );

    expect(due(PaywallMoment.onboarding), isFalse);
    expect(PaywallMoment.workoutDone.tip, isNull);
    expect(due(PaywallMoment.workoutDone), isTrue);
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
