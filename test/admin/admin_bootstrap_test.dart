import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/admin/admin_bootstrap.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/admin/admin_router.dart';
import 'package:get_workout/admin/announcement_destinations.dart';
import 'package:get_workout/admin/exercises/domain/admin_exercise_repository.dart';
import 'package:get_workout/admin/exercises/domain/exercise_admin_usecases.dart';
import 'package:get_workout/admin/programs/domain/admin_program_repository.dart';
import 'package:get_workout/admin/programs/domain/program_admin_usecases.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/functions_region.dart';
import 'package:get_workout/features/exercises/domain/content_rules.dart';
import 'package:mocktail/mocktail.dart';

import 'program_fixtures.dart';

class MockExerciseRepository extends Mock implements AdminExerciseRepository {}

class MockProgramRepository extends Mock implements AdminProgramRepository {}

void main() {
  test('the users pages call the deployed callables by name', () {
    expect(usersSetup.functionsRegion, functionsRegion);
    expect(
      [
        usersSetup.listFunction,
        usersSetup.findFunction,
        usersSetup.getFunction,
        usersSetup.grantPremiumFunction,
        usersSetup.revokePremiumFunction,
        usersSetup.setAdminFunction,
        usersSetup.deleteFunction,
      ],
      [
        'adminListUsers',
        'adminFindUser',
        'adminGetUser',
        'adminGrantPremium',
        'adminRevokePremium',
        'adminSetAdmin',
        'adminDeleteUser',
      ],
    );
  });

  late MockExerciseRepository exerciseRepository;
  late MockProgramRepository programRepository;
  late AnnouncementsSetup setup;

  setUp(() {
    exerciseRepository = MockExerciseRepository();
    programRepository = MockProgramRepository();
    when(() => exerciseRepository.watchAll())
        .thenAnswer((_) => Stream.value(exerciseRecords));
    when(() => programRepository.watchCards())
        .thenAnswer((_) => Stream.value([programRecord(programJson())]));
    setup = announcementsSetup(
      exercises: WatchExerciseRecords(exerciseRepository),
      programs: WatchProgramCards(programRepository),
    );
  });

  AnnouncementDestination destination(String label) =>
      setup.destinations.singleWhere((each) => each.label == label);

  test('announcements call the deployed callables by name', () {
    expect(setup.functionsRegion, functionsRegion);
    expect(setup.sendFunction, 'sendAnnouncement');
    expect(setup.cancelFunction, 'cancelAnnouncement');
    expect(setup.languages, languages);
    expect(setup.languages.first, 'en');
  });

  test('announcements open Today by default, or the app\'s routes', () {
    expect(setup.opens, 'Today');
    String link(String label, [String? id]) => destination(label).linkTo(id);
    expect(setup.destinations.map((each) => each.label), [
      'Programs',
      'Program generator',
      'Premium (paywall)',
      'Progress',
      'An exercise',
      'A catalogue program',
    ]);
    expect(link('Programs'), Routes.programs);
    expect(link('Program generator'), Routes.programGenerator);
    expect(link('Premium (paywall)'), Routes.paywall);
    expect(link('Progress'), Routes.progress);
    expect(link('An exercise', 'ex_squat'), Routes.exercise('ex_squat'));
    expect(link('A catalogue program', 'p 1'), Routes.catalogueProgram('p 1'));
    for (final each in setup.destinations) {
      final path = each.linkTo(each.needsItem ? 'x' : null);
      expect(isAppLink(path), isTrue, reason: path);
    }
  });

  test('the searches read the panel\'s exercises and programs', () async {
    final exercises = await destination('An exercise').search!('press');
    expect(exercises.valueOrNull?.map((item) => item.id), [
      'ex_dumbbell_press',
      'ex_old_press',
    ]);
    expect(exercises.valueOrNull?.last.detail, 'ex_old_press · retired');
    final programs = await destination('A catalogue program').search!('');
    expect(programs.valueOrNull?.single.id, 'pr_dumbbell_basics');
    expect(programs.valueOrNull?.single.label, 'Dumbbell Basics');
  });

  test('a search whose list fails says why', () async {
    when(() => exerciseRepository.watchAll())
        .thenAnswer((_) => Stream.error(const PermissionFailure()));
    final result = await destination('An exercise').search!('');
    expect(result.failureOrNull, isA<PermissionFailure>());
  });

  test('a search matches label or id, ignoring case, by label', () {
    const items = [
      AnnouncementItem(id: 'ex_squat', label: 'Squat'),
      AnnouncementItem(id: 'ex_bench', label: 'Bench Press'),
      AnnouncementItem(id: 'ex_front_squat', label: 'front Squat'),
    ];
    expect(matchingItems(items, '').map((i) => i.label), [
      'Bench Press',
      'front Squat',
      'Squat',
    ]);
    expect(matchingItems(items, ' SQUAT ').map((i) => i.id), [
      'ex_front_squat',
      'ex_squat',
    ]);
    expect(matchingItems(items, 'ex_bench').single.label, 'Bench Press');
    expect(
      matchingItems([
        for (var i = 0; i < 30; i++) AnnouncementItem(id: '$i', label: '$i'),
      ], ''),
      hasLength(announcementSearchLimit),
    );
  });

  test('the panel is named GetWorkout and opens on the dashboard', () {
    expect(adminPanel.name, 'GetWorkout');
    expect(adminPanel.grantedBy, 'tool/set_admin.sh');
    expect(adminPanel.home, AdminRoutes.dashboard);
  });
}
