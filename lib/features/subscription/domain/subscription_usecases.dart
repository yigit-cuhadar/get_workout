import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

/// The store's offering with yearly before monthly, as the paywall shows
/// them whatever order the store gives, its metadata and its id.
class GetPaywallOffering extends GetOffering {
  const GetPaywallOffering(super.repository);

  static const _order = [
    PlanPeriod.yearly,
    PlanPeriod.monthly,
    PlanPeriod.lifetime,
  ];

  @override
  Future<Result<Offering>> call([NoParams params = const NoParams()]) async =>
      (await super.call(params)).map(
        (offering) => Offering(
          [...offering.plans]..sort(
            (a, b) =>
                _order.indexOf(a.period).compareTo(_order.indexOf(b.period)),
          ),
          metadata: offering.metadata,
          id: offering.id,
        ),
      );
}
