import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/subscription/domain/subscription_usecases.dart';
import 'package:get_workout/features/subscription/presentation/trial_reminder_session.dart';

import '../../fake_trial_reminder.dart';

class _Entitlement extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  const trial = EntitlementActive(Entitlement(isActive: true, isInTrial: true));
  const paid = EntitlementActive(Entitlement(isActive: true));

  late _Entitlement entitlement;
  late StreamController<EntitlementState> states;
  late FakeTrialReminder reminder;

  setUp(() {
    entitlement = _Entitlement();
    states = StreamController.broadcast();
    reminder = FakeTrialReminder();
  });

  tearDown(() => states.close());

  Future<TrialReminderSession> start(EntitlementState initial) async {
    whenListen(entitlement, states.stream, initialState: initial);
    final session = TrialReminderSession(
      entitlement: entitlement,
      cancel: CancelTrialReminder(reminder),
    );
    addTearDown(session.cancel);
    await pumpEventQueue();
    return session;
  }

  test('unknown and in trial keep the reminder', () async {
    await start(const EntitlementUnknown());
    states.add(trial);
    await pumpEventQueue();
    expect(reminder.cancels, 0);
  });

  test('Premium known not in trial cancels it, once per change', () async {
    await start(trial);
    states
      ..add(paid)
      ..add(paid);
    await pumpEventQueue();
    expect(reminder.cancels, 1);

    states
      ..add(trial)
      ..add(const EntitlementInactive());
    await pumpEventQueue();
    expect(reminder.cancels, 2);
  });

  test('no Premium, then Premium without a trial, cancels each time', () async {
    await start(const EntitlementInactive());
    states.add(paid);
    await pumpEventQueue();
    expect(reminder.cancels, 2);
  });

  test('no Premium at start cancels it', () async {
    await start(const EntitlementInactive());
    expect(reminder.cancels, 1);
  });
}
