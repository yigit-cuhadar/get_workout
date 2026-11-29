import 'package:forge_purchases/paywall.dart';

import '../../settings/domain/user_settings.dart';

/// The moments the app shows the paywall by itself.
enum PaywallMoment {
  /// After onboarding's program suggestion.
  onboarding(Tip.onboardingPaywall),

  /// A free user leaving the summary (Done, back or Open programs; not
  /// Edit) of every [workoutPaywallEvery]th workout, from their first
  /// ([workoutPaywallDue]).
  workoutDone(null),

  /// Every app open of a free user while the offering is hard, until they
  /// have Premium (`hardPaywallGate`).
  appOpen(null);

  const PaywallMoment(this.tip);

  /// Marks a moment shown once per user in `settings.seenTips`; null for
  /// one that is not once.
  final Tip? tip;

  /// Whether this moment was shown to the user whose `settings.seenTips`
  /// is [seen], for [paywallMomentDue]: never for one that is not once;
  /// null while the settings are unknown.
  bool? shownIn(Set<Tip>? seen) => seen?.contains(tip);

  /// Whether the store setup can make this moment's paywall not
  /// dismissible ([offeringDismissible]); every other paywall always is.
  bool get offeringDecides => this != workoutDone;
}

/// How many finished workouts apart [PaywallMoment.workoutDone] shows.
const workoutPaywallEvery = 3;

/// Whether the summary of the user's [count]th finished workout offers the
/// paywall: the 1st, 4th, 7th and so on; never when the count is not known
/// (offline).
bool workoutPaywallDue(int? count) =>
    paywallDueEvery(count, workoutPaywallEvery);
