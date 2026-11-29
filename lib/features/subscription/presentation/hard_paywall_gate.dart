import 'package:forge_purchases/forge_purchases.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../domain/paywall_moment.dart';
import 'premium.dart';

/// The package's [HardPaywallGate] on [router]: the paywall at
/// [PaywallMoment.appOpen] shows once every open page is past the start
/// ([isPastStart]: not over onboarding, its end or the email verification
/// page), the app is not [blocked] and no other paywall is open.
HardPaywallGate hardPaywallGate({
  required GoRouter router,
  required EntitlementCubit entitlement,
  required GetOfferingHard offeringHard,
  required bool Function() blocked,
}) => HardPaywallGate(
  navigation: router.routerDelegate,
  entitlement: entitlement,
  offeringHard: offeringHard,
  mayShow: () {
    final open = openLocations(router.routerDelegate.currentConfiguration);
    return open.isNotEmpty &&
        open.every(isPastStart) &&
        !blocked() &&
        !paywallOpen(router);
  },
  show: () {
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null || !context.mounted) return null;
    return context.openPaywall(moment: PaywallMoment.appOpen);
  },
);
