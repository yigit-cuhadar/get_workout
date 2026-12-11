import 'dart:async';

import 'package:forge_purchases/forge_purchases.dart';

import '../../analytics/domain/analytics.dart';
import '../domain/paywall_benefits.dart';
import '../domain/paywall_moment.dart';
import '../domain/subscription_usecases.dart';

/// The package's paywall in this session's [layout] and [benefits]; given
/// [GetPaywallOffering], the yearly plan comes first and is selected. Logs
/// the A/B test's events: a view once the plans first show to a user
/// without Premium (a subscriber's paywall closes at once), and each
/// purchase; and each restore and the user closing it. A purchase that
/// starts a trial schedules its reminder, in [trialReminderText]. Opened at
/// [moment]
/// (null: by the user); [closable] is the offering's to decide at a moment
/// that [PaywallMoment.offeringDecides].
class PremiumPaywallCubit extends TrackedPaywallCubit {
  PremiumPaywallCubit({
    required super.getOffering,
    required super.purchasePlan,
    required super.restorePurchases,
    required GetPaywallLayout getLayout,
    required GetPaywallBenefits getBenefits,
    required this._analytics,
    required bool Function() isPremium,
    required this._scheduleTrialReminder,
    required this._trialReminderText,
    this.moment,
    this._now = DateTime.now,
  }) : layout = getLayout(),
       benefits = getBenefits(),
       super(
         isEntitled: isPremium,
         offeringDecides: moment?.offeringDecides ?? false,
       );

  final PaywallMoment? moment;

  /// Read once, when the paywall opens.
  final PaywallLayout layout;
  final PaywallBenefits benefits;
  final Analytics _analytics;
  final ScheduleTrialReminder _scheduleTrialReminder;
  final DateTime Function() _now;

  /// The reminder's words, in the app's language when it is scheduled.
  final ({String title, String body}) Function() _trialReminderText;

  @override
  void viewed(String? offeringId) => unawaited(
    _analytics.paywallView(
      layout: layout,
      benefits: benefits,
      moment: moment,
      offering: offeringId,
    ),
  );

  @override
  void purchased(Plan plan) {
    unawaited(
      _analytics.paywallPurchase(
        plan: plan.period,
        layout: layout,
        benefits: benefits,
        moment: moment,
      ),
    );
    if (plan.trial case final trial?) {
      final text = _trialReminderText();
      unawaited(
        _scheduleTrialReminder((
          start: _now(),
          trial: trial,
          title: text.title,
          body: text.body,
        )),
      );
    }
  }

  @override
  void restored({required bool entitled}) =>
      unawaited(_analytics.restore(premium: entitled));

  /// The user closed the paywall without Premium.
  void dismissed() => unawaited(_analytics.paywallClose(moment));
}
