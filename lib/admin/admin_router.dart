import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';
import 'package:go_router/go_router.dart';

import 'exercises/presentation/exercise_editor_page.dart';
import 'exercises/presentation/exercise_list_cubit.dart';
import 'exercises/presentation/exercise_list_page.dart';
import 'generator/presentation/generator_page.dart';
import 'programs/presentation/program_editor_page.dart';
import 'programs/presentation/program_list_cubit.dart';
import 'programs/presentation/program_list_page.dart';
import 'support/presentation/support_inbox_page.dart';

abstract final class AdminRoutes {
  static const dashboard = '/dashboard';
  static const exercises = '/exercises';
  static const newExercise = '$exercises/new';
  static String exercise(String id) => '$exercises/$id';
  static const programs = '/programs';
  static const newProgram = '$programs/new';
  static String program(String id) => '$programs/$id';
  static const generator = '/generator';
  static const announcements = '/announcements';
  static const supportInbox = '/support';
  static const appSettings = '/app-settings';
}

final _generatorPage = GlobalKey<GeneratorPageState>();
// One per route, so no two of a kind are ever in the tree at once.
final _newExercisePage = GlobalKey<ExerciseEditorPageState>();
final _exercisePage = GlobalKey<ExerciseEditorPageState>();
final _newProgramPage = GlobalKey<ProgramEditorPageState>();
final _programPage = GlobalKey<ProgramEditorPageState>();

/// The menu, in order.
final adminSections = [
  AdminSection(
    label: 'Dashboard',
    path: AdminRoutes.dashboard,
    route: GoRoute(
      path: AdminRoutes.dashboard,
      builder: (_, _) => const DashboardPage(),
    ),
  ),
  usersSection(group: 'People'),
  AdminSection(
    group: 'People',
    label: 'Support inbox',
    count: const NewThreadCount(),
    path: AdminRoutes.supportInbox,
    route: GoRoute(
      path: AdminRoutes.supportInbox,
      builder: (_, _) => const SupportInboxPage(),
    ),
  ),
  AdminSection(
    group: 'Content',
    label: 'Exercises',
    path: AdminRoutes.exercises,
    // The list lives while any exercise page is open, so its search and
    // filters survive a trip to the editor.
    route: ShellRoute(
      builder: (_, _, child) =>
          BlocProvider(create: (_) => sl<ExerciseListCubit>(), child: child),
      routes: [
        GoRoute(
          path: AdminRoutes.exercises,
          builder: (_, _) => const ExerciseListPage(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) =>
                  ExerciseEditorPage(key: _newExercisePage, id: null),
              // Unsaved changes are asked about before they are lost.
              onExit: (_, _) =>
                  _newExercisePage.currentState?.mayLeave() ?? true,
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => ExerciseEditorPage(
                key: _exercisePage,
                id: state.pathParameters['id'],
              ),
              onExit: (_, _) => _exercisePage.currentState?.mayLeave() ?? true,
            ),
          ],
        ),
      ],
    ),
  ),
  AdminSection(
    group: 'Content',
    label: 'Programs',
    path: AdminRoutes.programs,
    // Like the exercises: the list outlives a trip to the editor.
    route: ShellRoute(
      builder: (_, _, child) =>
          BlocProvider(create: (_) => sl<ProgramListCubit>(), child: child),
      routes: [
        GoRoute(
          path: AdminRoutes.programs,
          builder: (_, _) => const ProgramListPage(),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, _) =>
                  ProgramEditorPage(key: _newProgramPage, id: null),
              // Unsaved changes are asked about before they are lost.
              onExit: (_, _) =>
                  _newProgramPage.currentState?.mayLeave() ?? true,
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => ProgramEditorPage(
                key: _programPage,
                id: state.pathParameters['id'],
              ),
              onExit: (_, _) => _programPage.currentState?.mayLeave() ?? true,
            ),
          ],
        ),
      ],
    ),
  ),
  AdminSection(
    group: 'Content',
    label: 'Generator',
    path: AdminRoutes.generator,
    route: GoRoute(
      path: AdminRoutes.generator,
      builder: (_, _) => GeneratorPage(key: _generatorPage),
      // Unpublished changes are asked about before they are lost.
      onExit: (_, _) => _generatorPage.currentState?.mayLeave() ?? true,
    ),
  ),
  AdminSection(
    group: 'Content',
    label: 'Announcements',
    path: AdminRoutes.announcements,
    route: GoRoute(
      path: AdminRoutes.announcements,
      builder: (_, _) => const AnnouncementsPage(),
    ),
  ),
  AdminSection(
    group: 'App',
    label: 'App settings',
    path: AdminRoutes.appSettings,
    route: GoRoute(
      path: AdminRoutes.appSettings,
      builder: (_, _) => const AppSettingsPage(),
    ),
  ),
];

/// The GetWorkout panel.
final adminPanel = AdminPanel(
  name: 'GetWorkout',
  grantedBy: 'tool/set_admin.sh',
  home: AdminRoutes.dashboard,
  sections: adminSections,
);
