import 'dart:async';

import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

import '../../analytics/domain/analytics.dart';
import '../domain/paywall_benefits.dart';
import '../domain/paywall_moment.dart';
import '../domain/subscription_usecases.dart';

/// The package's paywall in this session's [layout] and [benefits]; given
/// [GetPaywallOffering], the yearly plan comes first and is selected. Logs
/// the A/B test's events: a view once the plans first show to a user
/// without Premium (a subscriber's paywall closes at once), and each
/// purchase, a pending one approved while it is open included; and each
/// purchase that ended without Premium, the first failed load, each
/// restore and the user closing it after a view. A purchase that starts a
/// trial schedules its reminder, in [trialReminderText]. Opened at [moment]
/// (null: by the user, with [opener]); [closable] is the offering's to
/// decide at a moment that [PaywallMoment.offeringDecides].
class PremiumPaywallCubit extends TrackedPaywallCubit {
  PremiumPaywallCubit({
    required super.getOffering,
    required super.purchasePlan,
    required super.restorePurchases,
    required GetPaywallLayout getLayout,
    required GetPaywallBenefits getBenefits,
    required this._analytics,
    required this._isPremium,
    required this._scheduleTrialReminder,
    required this._trialReminderText,
    this.moment,
    this.opener,
    this._now = DateTime.now,
  }) : layout = getLayout(),
       benefits = getBenefits(),
       super(
         isEntitled: _isPremium,
         offeringDecides: moment?.offeringDecides ?? false,
       );

  final PaywallMoment? moment;
  final PaywallOpener? opener;

  /// Read once, when the paywall opens.
  final PaywallLayout layout;
  final PaywallBenefits benefits;
  final Analytics _analytics;
  final bool Function() _isPremium;
  final ScheduleTrialReminder _scheduleTrialReminder;
  final DateTime Function() _now;

  /// The reminder's words, in the app's language when it is scheduled.
  final ({String title, String body}) Function() _trialReminderText;

  bool _viewed = false;
  bool _loadFailed = false;

  @override
  void viewed(String? offeringId) {
    _viewed = true;
    unawaited(
      _analytics.paywallView(
        layout: layout,
        benefits: benefits,
        moment: moment,
        opener: opener,
        offering: offeringId,
      ),
    );
  }

  /// Once per paywall, retries included; none for a user with Premium,
  /// whose paywall closes at once.
  @override
  void offeringFailed(Failure failure) {
    if (_loadFailed || _isPremium()) return;
    _loadFailed = true;
    unawaited(_analytics.paywallLoadFail(moment: moment, opener: opener));
  }

  @override
  void purchaseMissed(Plan plan, PurchaseMiss reason) => unawaited(
    _analytics.paywallPurchaseFail(
      reason: reason,
      plan: plan.period,
      layout: layout,
      benefits: benefits,
      moment: moment,
      opener: opener,
    ),
  );

  @override
  void purchased(Plan plan) {
    unawaited(
      _analytics.paywallPurchase(
        plan: plan.period,
        trial: plan.trial != null,
        layout: layout,
        benefits: benefits,
        moment: moment,
        opener: opener,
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

  /// The user closed the paywall without Premium; logged only after a
  /// view, so a paywall that never showed its plans counts no close.
  void dismissed() {
    if (!_viewed) return;
    unawaited(_analytics.paywallClose(moment: moment, opener: opener));
  }
}
