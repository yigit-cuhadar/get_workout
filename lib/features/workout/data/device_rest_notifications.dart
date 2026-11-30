import 'dart:io';

import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';

import '../../settings/domain/user_settings.dart';
import '../domain/rest_notifications.dart';

/// [RestNotifications] over the app's local notifications, waiting until
/// they are initialised. The device's permission is [_access]'s, which
/// notes every request; that the user was asked about the rest
/// notification on this device is an empty file in [_directory].
class DeviceRestNotifications implements RestNotifications {
  const DeviceRestNotifications(
    this._notifications,
    this._directory,
    this._access, {
    required this.channelName,
    required this.channelDescription,
  });

  final Future<Notifications> _notifications;
  final Future<Directory> Function() _directory;
  final NotificationAccessRepository _access;

  /// What the system's notification settings call the channel of [alert].
  final String Function(RestAlert alert) channelName;
  final String channelDescription;

  /// The bundled chime: `res/raw/chime.wav` on Android, `chime.caf` on iOS.
  static const chime = NotificationSound('chime');

  /// The channel of [alert]: Android fixes a channel's sound and vibration
  /// when it is created, so each alert has its own.
  NotificationChannel channelOf(RestAlert alert) => NotificationChannel(
    id: switch (alert) {
      RestAlert.chimeVibrate => 'rest_chime_vibrate',
      RestAlert.chime => 'rest_chime',
      RestAlert.vibrate => 'rest_vibrate',
      RestAlert.off => 'rest_silent',
    },
    name: channelName(alert),
    description: channelDescription,
    importance: Importance.high,
    sound: alert.chimes ? chime : NotificationSound.silent,
    vibrate: alert.vibrates,
    // Scheduled as a rest starts on iOS, so never shown over the app.
    inFront: false,
  );

  /// The rest notification's id; other notifications use others.
  static const id = 1;

  @override
  Future<Result<bool>> allowed() => _access.allowed();

  @override
  Future<Result<bool>> request() async {
    final granted = await _access.request();
    final notifications = await _notifications;
    if (granted.valueOrNull == true &&
        (await notifications.canScheduleExact()).valueOrNull == false) {
      // Refused or failed, the notification falls back to an inexact alarm.
      await notifications.requestExact();
    }
    return granted;
  }

  @override
  Future<Result<void>> schedule(
    DateTime at, {
    required String title,
    required String body,
    required RestAlert alert,
  }) async => (await _notifications).scheduleAt(
    id,
    at,
    title: title,
    body: body,
    channel: channelOf(alert),
  );

  @override
  Future<Result<void>> cancel() async => (await _notifications).cancel(id);

  @override
  Future<Result<bool>> askedHere() =>
      guard(() async => (await _marker()).exists());

  @override
  Future<Result<void>> markAskedHere() => guard(() async {
    final marker = await _marker();
    await marker.parent.create(recursive: true);
    await marker.writeAsString('');
  });

  Future<File> _marker() async =>
      File('${(await _directory()).path}/rest_notifications_asked');
}
