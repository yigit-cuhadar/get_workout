import 'package:forge_core/forge_core.dart';
import 'package:get_it/get_it.dart';

import 'domain/recovery_usecases.dart';
import 'presentation/recovery_cubit.dart';

/// Registers the recovery map. Needs `AuthModule` and `WorkoutModule`,
/// whose use cases and active workout it reads.
class RecoveryModule implements FeatureModule {
  const RecoveryModule();

  @override
  void register(GetIt sl) {
    sl
      ..registerFactory(() => WatchRecoveryWorkouts(sl()))
      ..registerFactory(() => const GetRecovery())
      // One per Today page and per Recovery page.
      ..registerFactory(
        () => RecoveryCubit(
          watchAuthUser: sl(),
          watchWorkouts: sl(),
          getRecovery: sl(),
          activeWorkout: sl(),
        ),
      );
  }
}
