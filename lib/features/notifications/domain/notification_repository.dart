import 'package:forge_core/forge_core.dart';

import 'reminder_plan.dart';

/// A notification to have pending, with its text.
typedef ReminderNotice = ({int id, DateTime at, String title, String body});

/// The device's local notifications as reminders use them; whether the
/// device lets the app notify is forge_notifications'
/// `NotificationAccessRepository`.
abstract interface class NotificationRepository {
  /// Follows a device time zone change.
  Future<Result<void>> refreshTimeZone();

  /// Makes the pending reminders of [kind] exactly [wanted]: schedules what
  /// is missing or differs, cancels the rest of that kind, and leaves equal
  /// ones alone. Every notice is tried; the last failure is returned.
  Future<Result<void>> syncReminders(
    ReminderKind kind,
    List<ReminderNotice> wanted,
  );
}

/// Which announcements a device takes: those of its [language], and of
/// the user's Premium state ([premium]; null while unknown).
typedef AnnouncementAudience = ({String language, bool? premium});

/// The announcements' FCM topics (forge_messaging's `LanguageTopics`,
/// forge_functions' `send_announcement.ts`):
/// `announcements_<language>` for everyone, and `announcements_<language>_free`
/// or `_premium` for the user's Premium state.
abstract final class AnnouncementTopics {
  static const prefix = 'announcements';
  static const free = 'free';
  static const premium = 'premium';
}
