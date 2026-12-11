import '../../profile/domain/obstacle.dart';

/// How the paywall shows what Premium gives: the arms of the benefits A/B
/// test, each with its Remote Config and analytics [code].
enum PaywallBenefits {
  /// Three pictured rows, the obstacle's first. The default.
  rows('rows'),

  /// A Free / Premium table.
  table('table');

  const PaywallBenefits(this.code);

  final String code;
}

/// The Remote Config key holding the benefits' code ([PaywallBenefits]);
/// [paywallBenefitsDefault] until the server sends one.
const paywallBenefitsKey = 'paywall_benefits';

const paywallBenefitsDefault = 'rows';

/// For debug builds: an arm picked in the app over Remote Config's; null
/// follows Remote Config. In memory until restart.
class PaywallBenefitsOverride {
  PaywallBenefits? benefits;
}

/// This session's benefits arm: the code [read] gives, [PaywallBenefits.rows]
/// for an unknown or empty one; an override's arm wins.
class GetPaywallBenefits {
  const GetPaywallBenefits(this._read, {this._override});
  final String Function() _read;
  final PaywallBenefitsOverride? _override;

  PaywallBenefits call() {
    if (_override?.benefits case final benefits?) return benefits;
    final code = _read();
    return PaywallBenefits.values.firstWhere(
      (benefits) => benefits.code == code,
      orElse: () => PaywallBenefits.rows,
    );
  }
}

/// One row of [PaywallBenefits.rows].
enum PaywallBenefit {
  /// Estimated max, body weight and sets per muscle.
  strength,

  /// Smart progression.
  progression,

  /// The recovery map, every program, plates and calculators.
  recovery,
}

/// The rows in the order the paywall shows them: the one answering
/// [obstacle] first, the rest in [PaywallBenefit] order; that order alone
/// while the obstacle is unknown.
List<PaywallBenefit> benefitOrder(Obstacle? obstacle) {
  final first = switch (obstacle) {
    Obstacle.progress || Obstacle.motivation => PaywallBenefit.strength,
    Obstacle.dontKnowWhat || Obstacle.form => PaywallBenefit.progression,
    Obstacle.time => PaywallBenefit.recovery,
    null => null,
  };
  return [
    ?first,
    ...PaywallBenefit.values.where((benefit) => benefit != first),
  ];
}
