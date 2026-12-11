import 'dart:async';

import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

import '../domain/subscription_usecases.dart';

/// Cancels the trial reminder once Premium is known not to be in a trial:
/// bought outright, ended, or never started. Unknown changes nothing.
class TrialReminderSession {
  TrialReminderSession({
    required EntitlementCubit entitlement,
    required CancelTrialReminder cancel,
  }) {
    Stream<bool?> inTrial() async* {
      yield _inTrial(entitlement.state);
      yield* entitlement.stream.map(_inTrial);
    }

    _subscription = inTrial()
        .distinct()
        .where((inTrial) => inTrial == false)
        .listen((_) async {
          final result = await cancel(const NoParams());
          if (result.failureOrNull case final failure?) {
            Log.e('trial', 'cancelling the reminder failed', failure);
          }
        });
  }

  late final StreamSubscription<bool?> _subscription;

  static bool? _inTrial(EntitlementState state) => switch (state) {
    EntitlementUnknown() => null,
    EntitlementInactive() => false,
    EntitlementActive(:final entitlement) => entitlement.isInTrial,
  };

  Future<void> cancel() => _subscription.cancel();
}
