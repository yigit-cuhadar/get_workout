import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/functions_region.dart';
import '../analytics/domain/analytics.dart';
import '../workout/presentation/active_workout_cubit.dart';
import 'data/device_account_data.dart';

/// Registers `forge_account` over `settings.analyticsConsent` of
/// `users/{uid}` and the callable `deleteAccount` (spec/data-model.md),
/// with what this device keeps of a user. Needs `AuthModule`,
/// `NotificationsModule`, `WorkoutModule`, `BodyModule` (whose kept
/// workouts and photos deletion removes) and `AnalyticsModule`, and the
/// [telemetry] that `forge_firebase`'s `initFirebase` returned.
class AppAccountModule implements FeatureModule {
  const AppAccountModule({required this.telemetry});

  final Telemetry telemetry;

  /// Where each user's analytics consent is stored: the settings feature
  /// writes the rest of `settings` with merges, so neither overwrites the
  /// other.
  static const consentCollection = 'users';
  static const consentField = 'settings.analyticsConsent';

  /// The callable that deletes an account (`functions/src/index.ts`).
  static const deleteFunction = 'deleteAccount';

  /// Call right after `initFirebase`, before anything uses
  /// Firestore: removes the offline copy of a deleted account that could
  /// not be removed then.
  static Future<void> clearDeletedAccountCache() =>
      DeviceAccountData.clearOfflineCopyIfMarked(
        getApplicationSupportDirectory,
        FirebaseFirestore.instance,
      );

  @override
  void register(GetIt sl) {
    sl.registerSingleton<Telemetry>(telemetry);
    const AccountModule(
      collectUnanswered: true,
      consentCollection: consentCollection,
      consentField: consentField,
      deleteFunction: deleteFunction,
      functionsRegion: functionsRegion,
    ).register(sl);
    sl
      ..registerLazySingleton<LocalAccountData>(
        () => DeviceAccountData(
          sl(),
          sl.getAsync<Notifications>(),
          getApplicationSupportDirectory,
          FirebaseFirestore.instance,
          releaseWorkouts: sl<ActiveWorkoutCubit>().releaseUser,
          resumeWorkouts: sl<ActiveWorkoutCubit>().resumeUser,
          stopPhotoBackup: sl(),
          resumePhotoBackup: sl(),
          forgetPhotos: sl(),
        ),
      )
      ..registerLazySingleton<AccountEvents>(() => sl<Analytics>());
  }
}
