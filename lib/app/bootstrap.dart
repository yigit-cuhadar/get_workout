import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:forge_app_gate/forge_app_gate.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_device/forge_device.dart';
import 'package:forge_firebase/forge_firebase.dart';
import 'package:forge_messaging/forge_messaging.dart';
import 'package:forge_remote_config/forge_remote_config.dart';
import 'package:forge_review/forge_review.dart';
import 'package:intl/intl.dart';

import '../core/offline_reports.dart';
import '../features/body/body_module.dart';
import '../features/account/account_module.dart';
import '../features/analytics/analytics_module.dart';
import '../features/calculators/calculators_module.dart';
import '../features/calendar/calendar_module.dart';
import '../features/cardio/cardio_module.dart';
import '../features/exercises/exercises_module.dart';
import '../features/feedback/feedback_module.dart';
import '../features/generator/generator_module.dart';
import '../features/notifications/notifications_module.dart';
import '../features/profile/profile_module.dart';
import '../features/programs/programs_module.dart';
import '../features/progress/progress_module.dart';
import '../features/settings/settings_module.dart';
import '../features/today/today_module.dart';
import '../features/steps/steps_module.dart';
import '../features/recovery/recovery_module.dart';
import '../features/volume/volume_module.dart';
import '../features/strength/strength_module.dart';
import '../features/workout/workout_module.dart';
import '../features/subscription/subscription_module.dart';
import 'app.dart';
import 'remote_config_fetch.dart';

/// Composition root: every feature module is registered here.
Future<void> bootstrap(AppEnv env, FirebaseOptions options) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Arabic dates in the Western digits every other figure of the app uses.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  final telemetry = await initFirebase(
    options: options,
    env: env,
    collectUnanswered: true,
  );
  Log.onError = exceptOffline(Log.onError!);
  await AppAccountModule.clearDeletedAccountCache();
  const RemoteConfigModule(
    defaults: {
      ...SubscriptionModule.remoteConfigDefaults,
      ...AppGateModule.remoteConfigDefaults,
    },
    backend: FirebaseRemoteConfigBackend(
      // Debug builds pick up a console change on the second launch after it.
      minimumFetchInterval: kReleaseMode
          ? remoteConfigFetchInterval
          : Duration(minutes: 1),
    ),
  ).register(sl);
  // Local only (the fetch runs in the background), alongside the restore. A
  // failure is logged and leaves the defaults.
  final remoteConfig = sl<RemoteConfigRepository>().initialize();
  await telemetry.restore(FirebaseAuth.instance.currentUser?.uid);
  await remoteConfig;
  sl.registerSingleton<AppEnv>(env);
  registerModules([
    AppGateModule(
      appStore: Uri.parse('https://apps.apple.com/app/id6836913044'),
      playStore: Uri.parse(
        'https://play.google.com/store/apps/details?id=com.getworkout.app',
      ),
    ),
    const AuthModule(guestStart: true),
    const SettingsModule(),
    const NotificationsModule(),
    const ProfileModule(),
    const CardioModule(),
    const CalculatorsModule(),
    const ExercisesModule(),
    const ProgramsModule(
      completedDays: WorkoutModule.completedDays,
      premium: SubscriptionModule.premiumStatus,
      showPremium: SubscriptionModule.showPaywall,
      showProgramLimit: SubscriptionModule.showProgramLimitPaywall,
      showMuscleVolume: SubscriptionModule.showMuscleVolumePaywall,
    ),
    const GeneratorModule(),
    const WorkoutModule(),
    AppAccountModule(telemetry: telemetry),
    const AnalyticsModule(),
    const VolumeModule(),
    const RecoveryModule(),
    const StrengthModule(),
    const CalendarModule(),
    const TodayModule(),
    const ProgressModule(),
    healthModule(platform: defaultTargetPlatform, release: kReleaseMode),
    const StepsModule(),
    const BodyModule(),
    const DeviceModule(),
    const FeedbackModule(),
    const DevicesModule(devices: NotificationsModule.devices),
    const ReviewModule(rules: FeedbackModule.reviewRules),
    SubscriptionModule(
      backend: purchasesBackend(
        platform: defaultTargetPlatform,
        release: kReleaseMode,
      ),
      pastOnboarding: ProfileModule.pastOnboarding,
    ),
  ]);
  // Local only, from what the last launch fetched; the fetch runs behind.
  await sl<AppGateCubit>().start();
  runApp(const App());
}
