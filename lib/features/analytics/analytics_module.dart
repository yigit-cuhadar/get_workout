import 'package:forge_analytics/forge_analytics.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_it/get_it.dart';

import 'domain/analytics.dart';
import 'presentation/analytics_session.dart';

/// Registers the app's analytics over the `Telemetry` of `AppAccountModule`,
/// forge_analytics' account analytics (`AuthModule`), and the session that
/// keeps the user properties current, which needs `ProfileModule`,
/// `ProgramsModule`, `SettingsModule` and `SubscriptionModule`.
class AnalyticsModule implements FeatureModule {
  const AnalyticsModule();

  @override
  void register(GetIt sl) {
    sl
      ..registerLazySingleton(() => Analytics(sl()))
      ..registerLazySingleton(
        () => AccountAnalytics(watchAuthUser: sl(), telemetry: sl()),
        dispose: (analytics) => analytics.cancel(),
      )
      ..registerLazySingleton(
        () => AnalyticsSession(
          profile: sl(),
          entitlement: sl(),
          programs: sl(),
          settings: sl(),
          analytics: sl(),
        ),
        dispose: (session) => session.cancel(),
      );
  }
}
