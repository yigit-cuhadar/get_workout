import 'dart:async';

import 'package:forge_purchases/forge_purchases.dart';

import '../../analytics/domain/analytics.dart';
import '../domain/paywall_moment.dart';
import '../domain/subscription_usecases.dart';

/// The package's paywall in this session's [layout]; given
/// [GetPaywallOffering], the yearly plan comes first and is selected. Logs
/// the A/B test's events: a view once the plans first show to a user
/// without Premium (a subscriber's paywall closes at once), and each
/// purchase; and each restore and the user closing it. Opened at [moment]
/// (null: by the user); [closable] is the offering's to decide at a moment
/// that [PaywallMoment.offeringDecides].
class PremiumPaywallCubit extends TrackedPaywallCubit {
  PremiumPaywallCubit({
    required super.getOffering,
    required super.purchasePlan,
    required super.restorePurchases,
    required GetPaywallLayout getLayout,
    required this._analytics,
    required bool Function() isPremium,
    this.moment,
  }) : layout = getLayout(),
       super(
         isEntitled: isPremium,
         offeringDecides: moment?.offeringDecides ?? false,
       );

  final PaywallMoment? moment;

  /// Read once, when the paywall opens.
  final PaywallLayout layout;
  final Analytics _analytics;

  @override
  void viewed(String? offeringId) => unawaited(
    _analytics.paywallView(
      layout: layout,
      moment: moment,
      offering: offeringId,
    ),
  );

  @override
  void purchased(Plan plan) => unawaited(
    _analytics.paywallPurchase(
      plan: plan.period,
      layout: layout,
      moment: moment,
    ),
  );

  @override
  void restored({required bool entitled}) =>
      unawaited(_analytics.restore(premium: entitled));

  /// The user closed the paywall without Premium.
  void dismissed() => unawaited(_analytics.paywallClose(moment));
}
