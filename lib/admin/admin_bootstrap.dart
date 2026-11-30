import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../app/functions_region.dart';
import '../features/exercises/domain/content_rules.dart';
import 'admin_functions.dart';
import 'announcement_destinations.dart';
import 'admin_router.dart';
import 'app_settings/app_settings_admin_module.dart';
import 'dashboard/dashboard_admin_module.dart';
import 'exercises/domain/exercise_admin_usecases.dart';
import 'exercises/exercise_admin_module.dart';
import 'generator/generator_admin_module.dart';
import 'programs/domain/program_admin_usecases.dart';
import 'programs/program_admin_module.dart';
import 'support/support_admin_module.dart';
import 'workout_activity.dart';

const usersSetup = UsersSetup(
  functionsRegion: functionsRegion,
  listFunction: AdminFunctions.listUsers,
  findFunction: AdminFunctions.findUser,
  getFunction: AdminFunctions.getUser,
  grantPremiumFunction: AdminFunctions.grantPremium,
  revokePremiumFunction: AdminFunctions.revokePremium,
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

/// Composition root of the admin panel; the mobile app's is
/// `lib/app/bootstrap.dart`, and the two share no registrations.
Future<void> bootstrapAdmin(AppEnv env, FirebaseOptions options) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Not forge_firebase's initFirebase: Crashlytics has no web support, and
  // an internal tool collects no analytics.
  await Firebase.initializeApp(options: options);
  sl.registerSingleton<AppEnv>(env);
  registerModules(const [
    AuthModule(),
    AdminAccessModule(),
    DashboardAdminModule(),
    UserAdminModule(usersSetup),
    ExerciseAdminModule(),
    ProgramAdminModule(),
    GeneratorAdminModule(),
    SupportAdminModule(),
    AppSettingsAdminModule(),
  ]);
  // After the exercise and program modules, whose lists it searches.
  AnnouncementAdminModule(announcementsSetup(exercises: sl(), programs: sl()))
      .register(sl);
  runApp(AdminApp(env: env, projectId: options.projectId, panel: adminPanel));
}
