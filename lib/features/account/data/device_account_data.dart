import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';

import '../../body/domain/body_usecases.dart';
import '../../workout/domain/workout_repository.dart';

/// A user's data on this device: their kept workouts (in progress and
/// waiting to sync), their progress photos and photo backup queue, every
/// scheduled notification (rest and reminders all belong to whoever is
/// signed in), and Firestore's offline copy. Their writes are the workout
/// in progress, which stops keeping and syncing, and the photo backup.
///
/// [clear] removes the offline copy at once, while the deleted user is still
/// signed in, so nothing the next guest enters is in it. A marker file in
/// [_directory] stays until that worked; [clearOfflineCopyIfMarked] tries
/// again at the next start.
class DeviceAccountData implements LocalAccountData {
  const DeviceAccountData(
    this._workouts,
    this._notifications,
    this._directory,
    this._firestore, {
    required this._releaseWorkouts,
    required this._resumeWorkouts,
    required this._stopPhotoBackup,
    required this._resumePhotoBackup,
    required this._forgetPhotos,
  });

  /// The workout in progress stops writing for the user, and starts again.
  final Future<void> Function(String uid) _releaseWorkouts;
  final Future<void> Function() _resumeWorkouts;

  final StopBodyPhotoBackup _stopPhotoBackup;
  final ResumeBodyPhotoBackup _resumePhotoBackup;
  final ForgetBodyPhotos _forgetPhotos;
  final LocalWorkoutStore _workouts;
  final Future<Notifications> _notifications;
  final Future<Directory> Function() _directory;
  final FirebaseFirestore _firestore;

  static const _marker = 'clear_offline_copy';

  @override
  Future<void> holdWrites(String uid) async {
    await _releaseWorkouts(uid);
    await _stopPhotoBackup(uid);
  }

  @override
  Future<void> releaseWrites(String uid) async {
    await _resumePhotoBackup(uid);
    await _resumeWorkouts();
  }

  @override
  Future<Result<void>> clear(String uid) async {
    final results = await Future.wait([
      _forgetPhotos(uid),
      guard(() async {
        final marker = File('${(await _directory()).path}/$_marker');
        await marker.parent.create(recursive: true);
        await marker.writeAsString('', flush: true);
        await _clearOfflineCopy(_firestore, marker);
      }),
      _workouts.remove(uid),
      _notifications.then((notifications) => notifications.cancelAll()),
    ]);
    return results.firstWhere(
      (result) => !result.isOk,
      orElse: () => const Ok(null),
    );
  }

  /// Firestore starts anew on its next use; what listens to it now gets no
  /// more events, and everything listens again for the next user.
  static Future<void> _clearOfflineCopy(
    FirebaseFirestore firestore,
    File marker,
  ) async {
    // The offline copy cannot be cleared while Firestore runs.
    await firestore.terminate();
    await firestore.clearPersistence();
    await marker.delete();
  }

  /// Call at start, before anything uses [firestore]. What a guest entered
  /// since the deletion is sent first, waiting at most [pendingWritesWait];
  /// offline it is lost, as the deleted account's data must go. A failure
  /// is logged and the marker kept, so the next start tries again.
  static Future<void> clearOfflineCopyIfMarked(
    Future<Directory> Function() directory,
    FirebaseFirestore firestore, {
    Duration pendingWritesWait = const Duration(seconds: 5),
  }) async {
    final result = await guard(() async {
      final marker = File('${(await directory()).path}/$_marker');
      if (!marker.existsSync()) return;
      await guard(
        () => firestore.waitForPendingWrites().timeout(pendingWritesWait),
      );
      await _clearOfflineCopy(firestore, marker);
    });
    if (result.failureOrNull case final failure?) {
      Log.e('account', 'offline copy not cleared: ${failure.message}');
    }
  }
}
