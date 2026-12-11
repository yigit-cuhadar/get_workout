import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';
import 'package:get_workout/features/subscription/domain/subscription_usecases.dart';
import 'package:get_workout/features/subscription/domain/trial.dart';

/// Records the trial reminder instead of scheduling it on the device.
class FakeTrialReminder implements TrialReminder {
  final scheduled = <({DateTime at, String title, String body})>[];
  var cancels = 0;

  @override
  Future<Result<void>> schedule(
    DateTime at, {
    required String title,
    required String body,
  }) async {
    scheduled.add((at: at, title: title, body: body));
    return const Ok(null);
  }

  @override
  Future<Result<void>> cancel() async {
    cancels++;
    return const Ok(null);
  }
}

/// Notification access fixed at [granted].
class FixedNotificationAccess implements NotificationAccessRepository {
  FixedNotificationAccess({this.granted = false});

  bool granted;

  @override
  Future<Result<bool>> allowed() async => Ok(granted);

  @override
  Future<Result<bool>> request() async => Ok(granted);

  @override
  Future<Result<bool>> askedHere() async => const Ok(true);

  @override
  Future<Result<void>> openSettings() async => const Ok(null);
}

/// The paywall's reminder scheduling for tests that do not look at it.
ScheduleTrialReminder noTrialReminder() =>
    ScheduleTrialReminder(FakeTrialReminder(), FixedNotificationAccess());

/// The reminder's text in tests.
({String title, String body}) testTrialReminderText() =>
    (title: 'Trial ends', body: 'Cancel any time');
