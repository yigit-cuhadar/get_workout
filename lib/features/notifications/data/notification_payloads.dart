import 'package:forge_core/forge_core.dart';

import '../domain/reminder_plan.dart';

/// What a tapped notification opens.
enum NotificationTarget { workout, measurement, announcement }

/// The payloads of the app's notifications.
abstract final class NotificationPayloads {
  static const announcement = 'announcement';

  /// The workout in progress on the lock screen (Android); opens it like
  /// the iOS Live Activity, not through [targetOf].
  static const activeWorkout = 'active-workout';
  static const _reminder = 'reminder';

  static String reminder(ReminderKind kind) => '$_reminder:${kind.name}';

  /// Null for the rest notification, which has none, and an unknown
  /// reminder. Reminders scheduled before the payload lost its time and
  /// text hash (`reminder:<kind>:…`) still parse. Any other payload is a
  /// pushed announcement's: [announcement], or the link it carries
  /// (forge_messaging passes it as the payload), checked by [linkOf].
  static NotificationTarget? targetOf(String? payload) {
    if (payload == null || payload == activeWorkout) return null;
    final parts = payload.split(':');
    if (parts.first != _reminder) return NotificationTarget.announcement;
    if (parts.length < 2) return null;
    return switch (ReminderKind.values.asNameMap()[parts[1]]) {
      ReminderKind.workout => NotificationTarget.workout,
      ReminderKind.measurement => NotificationTarget.measurement,
      null => null,
    };
  }

  /// The path an announcement's [payload] links to, when it is a path in
  /// the app ([isAppLink]); null for [announcement] or anything else.
  static String? linkOf(String? payload) =>
      payload != null && isAppLink(payload) ? payload : null;
}
