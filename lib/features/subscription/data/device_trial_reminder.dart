import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';

import '../domain/trial.dart';

/// [TrialReminder] as a local notification on the app's `workout` channel,
/// once the notifications are initialised.
class DeviceTrialReminder implements TrialReminder {
  const DeviceTrialReminder(this._notifications);

  final Future<Notifications> _notifications;

  /// After the workout end notice's (4).
  static const id = 5;

  @override
  Future<Result<void>> schedule(
    DateTime at, {
    required String title,
    required String body,
  }) async =>
      (await _notifications).scheduleAt(id, at, title: title, body: body);

  @override
  Future<Result<void>> cancel() async => (await _notifications).cancel(id);
}
