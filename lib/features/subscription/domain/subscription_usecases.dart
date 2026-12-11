import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';
import 'package:forge_purchases/forge_purchases.dart';

import 'trial.dart';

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

typedef TrialReminderParams = ({
  DateTime start,
  OfferPeriod trial,
  String title,
  String body,
});

/// Schedules the [TrialReminder] of a trial just started
/// ([trialReminderAt]); nothing without leave to notify or for a trial too
/// short to remind of.
class ScheduleTrialReminder implements UseCase<void, TrialReminderParams> {
  const ScheduleTrialReminder(this._reminder, this._access);
  final TrialReminder _reminder;
  final NotificationAccessRepository _access;

  @override
  Future<Result<void>> call(TrialReminderParams params) async {
    final at = trialReminderAt(params.start, params.trial);
    if (at == null) return const Ok(null);
    final allowed = await _access.allowed();
    if (!(allowed.valueOrNull ?? false)) return allowed.map((_) {});
    return _reminder.schedule(at, title: params.title, body: params.body);
  }
}

class CancelTrialReminder implements UseCase<void, NoParams> {
  const CancelTrialReminder(this._reminder);
  final TrialReminder _reminder;

  @override
  Future<Result<void>> call(NoParams params) => _reminder.cancel();
}
