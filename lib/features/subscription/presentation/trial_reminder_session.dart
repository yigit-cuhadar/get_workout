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
    Stream<EntitlementState> states() async* {
      yield entitlement.state;
      yield* entitlement.stream;
    }

    // Keyed on the state, so no Premium followed by Premium without a
    // trial cancels again.
    _subscription = states().distinct().where(_outOfTrial).listen((_) async {
      final result = await cancel(const NoParams());
      if (result.failureOrNull case final failure?) {
        Log.e('trial', 'cancelling the reminder failed', failure);
      }
    });
  }

  late final StreamSubscription<EntitlementState> _subscription;

  static bool _outOfTrial(EntitlementState state) => switch (state) {
    EntitlementUnknown() => false,
    EntitlementInactive() => true,
    EntitlementActive(:final entitlement) => !entitlement.isInTrial,
  };

  Future<void> cancel() => _subscription.cancel();
}
