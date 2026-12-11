import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../app/functions_region.dart';
import '../app/remote_config_fetch.dart';
import '../features/exercises/domain/content_rules.dart';
import '../features/subscription/domain/paywall_layout.dart';
import 'admin_functions.dart';
import 'admin_router.dart';
import 'announcement_destinations.dart';
import 'app_settings_keys.dart';
import 'exercises/domain/exercise_admin_usecases.dart';
import 'exercises/exercise_admin_module.dart';
import 'generator/generator_admin_module.dart';
import 'programs/domain/program_admin_usecases.dart';
import 'programs/program_admin_module.dart';
import 'support/support_admin_module.dart';
import 'workout_activity.dart';
import 'workout_metrics.dart';

const usersSetup = UsersSetup(
  functionsRegion: functionsRegion,
  listFunction: AdminFunctions.listUsers,
  findFunction: AdminFunctions.findUser,
  getFunction: AdminFunctions.getUser,
  grantPremiumFunction: AdminFunctions.grantPremium,
  revokePremiumFunction: AdminFunctions.revokePremium,
  syncPremiumFunction: AdminFunctions.syncPremium,
  setAdminFunction: AdminFunctions.setAdmin,
  deleteFunction: AdminFunctions.deleteUser,
  activity: WorkoutActivity(),
);

/// The announcements page, its item searches reading the panel's exercise
/// and program lists through [exercises] and [programs].
AnnouncementsSetup announcementsSetup({
  required WatchExerciseRecords exercises,
  required WatchProgramCards programs,
}) => AnnouncementsSetup(
  functionsRegion: functionsRegion,
  sendFunction: AdminFunctions.sendAnnouncement,
  cancelFunction: AdminFunctions.cancelAnnouncement,
  languages: languages,
  opens: 'Today',
  destinations: announcementDestinations(
    exercises: (query) => searchItems(exercises(), exerciseItem, query),
    programs: (query) => searchItems(programs(), programItem, query),
  ),
);

/// As `dashboardConfig` in `functions/src/config.ts` has it.
const dashboardSetup = DashboardSetup(
  functionsRegion: functionsRegion,
  collection: 'dashboard',
  rangeFunction: AdminFunctions.dashboardRange,
  refreshFunction: AdminFunctions.dashboardRefresh,
  billingFunction: AdminFunctions.dashboardBilling,
  funnel: [
    FunnelStep(
      'onboardingComplete',
      'Onboarding complete',
      tile: DashboardTile.share('onboardingCompleted', 'Onboarding completed'),
    ),
    FunnelStep(
      'firstWorkout',
      'First workout',
      tile: DashboardTile.share('firstWorkout', 'First workout'),
    ),
    FunnelStep('paywallSeen', 'Paywall seen'),
  ],
  metrics: WorkoutMetrics(),
  // `dashboardConfig.paywallTest` counts these arms and plans.
  paywallTest: PaywallTestSetup(
    key: paywallLayoutKey,
    arms: {'a': 'A · List', 'b': 'B · Cards', 'c': 'C · Single'},
    plans: {'yearly': 'Yearly', 'monthly': 'Monthly'},
  ),
);

final appSettingsSetup = AppSettingsSetup(
  functionsRegion: functionsRegion,
  getFunction: AdminFunctions.appSettingsGet,
  publishFunction: AdminFunctions.appSettingsPublish,
  historyFunction: AdminFunctions.appSettingsHistory,
  groups: settingGroups,
  fetchInterval: remoteConfigFetchInterval,
);

/// Composition root of the admin panel; the mobile app's is
/// `lib/app/bootstrap.dart`, and the two share no registrations.
Future<void> bootstrapAdmin(AppEnv env, FirebaseOptions options) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Not forge_firebase's initFirebase: Crashlytics has no web support, and
  // an internal tool collects no analytics.
  await Firebase.initializeApp(options: options);
  sl.registerSingleton<AppEnv>(env);
  // Shared by every page that holds unsaved work: the editors and the
  // generator's rules.
  sl.registerLazySingleton<UnloadGuard>(platformUnloadGuard);
  registerModules([
    const AuthModule(),
    const AdminAccessModule(),
    const DashboardAdminModule(dashboardSetup),
    const UserAdminModule(usersSetup),
    const ExerciseAdminModule(),
    const ProgramAdminModule(),
    const GeneratorAdminModule(),
    const SupportAdminModule(),
    AppSettingsAdminModule(appSettingsSetup),
  ]);
  // After the exercise and program modules, whose lists it searches.
  AnnouncementAdminModule(announcementsSetup(exercises: sl(), programs: sl()))
      .register(sl);
  runApp(AdminApp(env: env, projectId: options.projectId, panel: adminPanel));
}
