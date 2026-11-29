import 'package:forge_notifications/forge_notifications.dart';

import '../../../l10n/app_localizations.dart';

/// The text of forge_notifications' `turnOnNotifying`, taken from the
/// app's localizations.
NotificationPermissionStrings localizedNotificationPermissionStrings(
  AppLocalizations l10n,
) => NotificationPermissionStrings(
  askTitle: l10n.remindersPermissionTitle,
  allow: l10n.remindersAllow,
  notNow: l10n.remindersLater,
  refusedTitle: l10n.notificationsOffTitle,
  refusedMessage: l10n.remindersBlocked,
  openSettings: l10n.remindersOpenSettings,
  close: l10n.close,
);
