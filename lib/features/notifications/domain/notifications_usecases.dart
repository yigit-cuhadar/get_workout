import 'package:forge_core/forge_core.dart';
import 'package:forge_messaging/forge_messaging.dart';
import 'package:forge_notifications/forge_notifications.dart';

import '../../analytics/domain/analytics.dart';
import 'notification_repository.dart';
import 'reminder_plan.dart';

typedef ReminderSync = ({ReminderKind kind, List<ReminderNotice> wanted});

/// Asks the device to let the app notify, as [RequestNotificationAccess];
/// each answer is a `permission_result`: allowed, refused, or unknown when
/// the request failed.
class AskNotificationAccess implements RequestNotificationAccess {
  const AskNotificationAccess(this._request, this._analytics);
  final RequestNotificationAccess _request;
  final Analytics _analytics;

  @override
  Future<Result<bool>> call(NoParams params) async {
    final result = await _request(params);
    await _analytics.permissionResult(
      AppPermission.notifications,
      switch (result) {
        Ok(value: true) => PermissionResult.allowed,
        Ok(value: false) => PermissionResult.refused,
        Err() => PermissionResult.unknown,
      },
    );
    return result;
  }
}

class RefreshTimeZone implements UseCase<void, NoParams> {
  const RefreshTimeZone(this._repository);
  final NotificationRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.refreshTimeZone();
}

class SyncReminders implements UseCase<void, ReminderSync> {
  const SyncReminders(this._repository);
  final NotificationRepository _repository;

  @override
  Future<Result<void>> call(ReminderSync params) =>
      _repository.syncReminders(params.kind, params.wanted);
}

/// Takes the announcements of [AnnouncementAudience]'s language, and once
/// the Premium state is known, of the free or the Premium users, leaving
/// the other and every other language's. False when nothing was followed
/// (iOS has no APNs token yet).
class FollowAnnouncements implements UseCase<bool, AnnouncementAudience> {
  const FollowAnnouncements(this._topics);
  final TopicRepository _topics;

  @override
  Future<Result<bool>> call(AnnouncementAudience audience) => _topics.follow(
    audience.language,
    segment: switch (audience.premium) {
      null => null,
      false => AnnouncementTopics.free,
      true => AnnouncementTopics.premium,
    },
  );
}
