import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/domain/custom_exercise_repository.dart';
import 'package:get_workout/features/exercises/domain/exercise_repository.dart';
import 'package:get_workout/features/exercises/domain/exercise_usecases.dart';
import 'package:get_workout/features/exercises/domain/user_library_repository.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/equipment_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/profile/domain/profile_repository.dart';
import 'package:get_workout/features/profile/domain/profile_usecases.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_cubit.dart';
import 'package:get_workout/features/programs/data/no_completed_days.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/catalogue_program.dart';
import 'package:get_workout/features/programs/domain/catalogue_queries.dart';
import 'package:get_workout/features/programs/domain/catalogue_repository.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/domain/program_repository.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/programs/presentation/catalogue_detail_cubit.dart';
import 'package:get_workout/features/programs/presentation/program_catalogue_cubit.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import 'fixtures.dart';
import '../../fake_analytics.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockCatalogueRepository extends Mock implements CatalogueRepository {}

class MockProgramRepository extends Mock implements ProgramRepository {}

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockUserLibraryRepository extends Mock implements UserLibraryRepository {}

class MockExerciseRepository extends Mock implements ExerciseRepository {}

class MockCustomExerciseRepository extends Mock
    implements CustomExerciseRepository {}

void main() {
  const member = AuthUser(id: 'u1', email: 'a@b.co');
  final days = [
    ProgramDay(name: 'Upper', items: [item('a'), item('b')]),
    ProgramDay(name: 'Lower', items: [item('c')]),
  ];
  final free = card('pr_free', order: 1);
  final paid = card(
    'pr_premium',
    premium: true,
    level: Level.advanced,
    goal: Goal.getStronger,
    daysPerWeek: 5,
    equipment: const [Equipment.barbell, Equipment.cable],
    profile: EquipmentProfile.fullGym,
    order: 2,
  );

  late MockAuthRepository auth;
  late MockCatalogueRepository catalogueRepository;
  late MockProgramRepository programRepository;
  late MockProfileRepository profiles;
  late MockUserLibraryRepository library;
  late StreamController<List<CatalogueProgram>> cards;
  late StreamController<UserProfile> profile;
  late StreamController<Set<Equipment>?> owned;
  late StreamController<List<Program>> userPrograms;
  late AuthUsers users;
  late FakePremium premiumStatus;
  late ProfileCubit profileCubit;
  late EquipmentCubit equipmentCubit;
  late ProgramCatalogueCubit catalogue;
  late ProgramListCubit list;
  late ExerciseCatalogueCubit exercises;

  setUpAll(() {
    registerFallbackValue(program());
    registerFallbackValue(
      ActiveProgram(
        programId: 'p1',
        schedule: const {1: 0},
        nextDayIndex: 0,
        nextDate: CalendarDate(2026, 11, 16),
        startedAt: DateTime(2026, 11, 15),
      ),
    );
  });

  setUp(() async {
    auth = MockAuthRepository();
    catalogueRepository = MockCatalogueRepository();
    programRepository = MockProgramRepository();
    profiles = MockProfileRepository();
    library = MockUserLibraryRepository();
    cards = StreamController.broadcast();
    profile = StreamController.broadcast();
    owned = StreamController.broadcast();
    userPrograms = StreamController.broadcast();
    users = AuthUsers();
    premiumStatus = FakePremium();

    when(() => auth.currentUser).thenReturn(member);
    when(auth.watchUser).thenAnswer((_) => Stream.value(member));
    when(catalogueRepository.watchPrograms).thenAnswer((_) => cards.stream);
    when(() => catalogueRepository.getDays(any()))
        .thenAnswer((_) async => Ok(days));
    when(() => profiles.watchProfile('u1')).thenAnswer((_) => profile.stream);
    when(() => library.watchEquipment('u1')).thenAnswer((_) => owned.stream);
    when(() => programRepository.watchPrograms('u1'))
        .thenAnswer((_) => userPrograms.stream);
    when(() => programRepository.watchActiveProgram('u1'))
        .thenAnswer((_) => Stream.value(null));
    when(() => programRepository.rejectedWrites)
        .thenAnswer((_) => const Stream.empty());
    when(() => programRepository.createProgram(any(), any()))
        .thenAnswer((_) async => const Ok('copy1'));
    when(() => programRepository.startProgram(any(), any()))
        .thenAnswer((_) async => const Ok(null));

    profileCubit = ProfileCubit(
      watchAuthUser: WatchAuthUser(auth),
      watchProfile: WatchProfile(profiles),
      updateProfile: UpdateProfile(profiles, SaveOwnedEquipment(library)),
    );
    equipmentCubit = EquipmentCubit(
      watchAuthUser: WatchAuthUser(auth),
      watchEquipment: WatchOwnedEquipment(library),
      saveEquipment: SaveOwnedEquipment(library),
    );
    final catalogueAuth = MockAuthRepository();
    // Like Firebase, the current user arrives on subscription.
    Stream<AuthUser?> watchUser() async* {
      yield member;
      yield* users.stream;
    }

    when(catalogueAuth.watchUser).thenAnswer((_) => watchUser());
    catalogue = ProgramCatalogueCubit(
      watchAuthUser: WatchAuthUser(catalogueAuth),
      retryDelay: Duration.zero,
      watchCatalogue: WatchCatalogue(catalogueRepository),
      watchPremium: WatchPremium(premiumStatus),
      profile: profileCubit,
      equipment: equipmentCubit,
    );
    list = ProgramListCubit(
      firstWeekday: DateTime.monday,
      watchAuthUser: WatchAuthUser(auth),
      watchPrograms: WatchPrograms(programRepository),
      watchActiveProgram: WatchActiveProgram(programRepository),
      watchCompletedDays: const WatchCompletedDays(NoCompletedDays()),
      watchRejectedWrites: WatchRejectedProgramWrites(programRepository),
      resolveMissedDay: ResolveMissedDay(programRepository),
      moveNextDay: MoveNextDay(programRepository),
      watchPremium: const WatchPremium(FixedPremium(false)),
    );
    final exerciseRepository = MockExerciseRepository();
    when(exerciseRepository.watchExercises)
        .thenAnswer((_) => Stream.value([move('a'), move('b'), move('c')]));
    final idle = MockAuthRepository();
    when(idle.watchUser).thenAnswer((_) => const Stream.empty());
    exercises = ExerciseCatalogueCubit(
      watchAuthUser: WatchAuthUser(idle),
      watchExercises: WatchExercises(exerciseRepository),
      watchCustomExercises: WatchCustomExercises(
        MockCustomExerciseRepository(),
      ),
      syncExercises: SyncExercises(exerciseRepository),
    );
    // The cubits follow the user once it arrives, a microtask on.
    await pumpEventQueue();
  });

  tearDown(() async {
    await catalogue.close();
    await list.close();
    await exercises.close();
    await profileCubit.close();
    await equipmentCubit.close();
  });

  group('ProgramCatalogueCubit', () {
    test(
      'the search keeps the names holding the text, with the filters',
      () async {
        cards.add([free, paid]);
        await pumpEventQueue();

        catalogue.search('  ${paid.text('en').name.toUpperCase()} ');
        expect(catalogue.state.searching, isTrue);
        expect(catalogue.state.shown('en'), [paid]);

        catalogue.toggleDays(free.daysPerWeek);
        expect(catalogue.state.shown('en'), isEmpty);

        catalogue
          ..clearFilters()
          ..search('');
        expect(catalogue.state.searching, isFalse);
        expect(catalogue.state.shown('en'), [free, paid]);
      },
    );

    test('loads the cards', () async {
      expect(catalogue.state.status, ProgramCatalogueStatus.loading);

      cards.add([free, paid]);
      await pumpEventQueue();

      expect(catalogue.state.status, ProgramCatalogueStatus.ready);
      expect(catalogue.state.visible, [free, paid]);
      expect(catalogue.state.dayOptions, [3, 5]);
    });

    test('offline before the first load, then the cards once online', () async {
      cards.addError(const NetworkFailure());
      await pumpEventQueue();
      expect(catalogue.state.status, ProgramCatalogueStatus.offline);

      cards.add([free]);
      await pumpEventQueue();
      expect(catalogue.state.status, ProgramCatalogueStatus.ready);
    });

    test('a failure offers a retry that listens again', () async {
      cards.addError(const PermissionFailure());
      await pumpEventQueue();
      expect(catalogue.state.status, ProgramCatalogueStatus.failure);

      catalogue.retry();
      await pumpEventQueue();
      cards.add([free]);
      await pumpEventQueue();

      expect(catalogue.state.status, ProgramCatalogueStatus.ready);
      verify(catalogueRepository.watchPrograms).called(2);
    });

    test('cards on screen stay after a failure, which listens again', () async {
      cards.add([free]);
      await pumpEventQueue();
      cards.addError(const PermissionFailure());
      await pumpEventQueue();

      expect(catalogue.state.status, ProgramCatalogueStatus.ready);
      expect(catalogue.state.programs, [free]);
      verify(catalogueRepository.watchPrograms).called(2);

      cards.add([free, paid]);
      await pumpEventQueue();
      expect(catalogue.state.programs, [free, paid]);
    });

    test('listens again for every user, and not while signed out', () async {
      cards.add([free]);
      await pumpEventQueue();
      verify(catalogueRepository.watchPrograms).called(1);

      users.add(null);
      await pumpEventQueue();
      verifyNever(catalogueRepository.watchPrograms);
      expect(catalogue.state.programs, [free]);

      users.add(const AuthUser(id: 'u2', isAnonymous: true));
      await pumpEventQueue();
      verify(catalogueRepository.watchPrograms).called(1);
    });

    test('filters, and clears them', () async {
      cards.add([free, paid]);
      await pumpEventQueue();

      catalogue
        ..toggleLevel(Level.advanced)
        ..toggleDays(5);
      expect(catalogue.state.visible, [paid]);
      catalogue.toggleGoal(Goal.buildMuscle);
      expect(catalogue.state.visible, isEmpty);
      catalogue.toggleGoal(Goal.buildMuscle);
      catalogue.toggleProfile(EquipmentProfile.dumbbells);
      expect(catalogue.state.visible, isEmpty);

      catalogue.clearFilters();
      expect(catalogue.state.filter, const CatalogueFilter());
      expect(catalogue.state.visible, [free, paid]);
    });

    test('fits my equipment uses the equipment the user owns', () async {
      cards.add([free, paid]);
      catalogue.setFitsMyEquipment(true);
      await pumpEventQueue();
      expect(catalogue.state.visible, [free, paid]);

      owned.add({Equipment.dumbbell, Equipment.bench});
      await pumpEventQueue();
      expect(catalogue.state.visible, [free]);
    });

    test('recommendations follow the profile and the equipment', () async {
      cards.add([free, paid]);
      profile.add(
        const UserProfile(
          goal: Goal.getStronger,
          level: Level.advanced,
          daysPerWeek: 5,
        ),
      );
      await pumpEventQueue();
      // A beginner program is two levels below.
      expect(catalogue.state.recommended.map((r) => r.program), [paid]);

      profile.add(
        const UserProfile(
          goal: Goal.buildMuscle,
          level: Level.beginner,
          daysPerWeek: 3,
        ),
      );
      await pumpEventQueue();
      expect(catalogue.state.recommended.map((r) => r.program), [free]);

      profile.add(
        const UserProfile(
          goal: Goal.buildMuscle,
          level: Level.intermediate,
          daysPerWeek: 4,
        ),
      );
      await pumpEventQueue();
      expect(catalogue.state.recommended.map((r) => r.program), [free, paid]);

      owned.add(EquipmentProfile.fullGym.equipment);
      await pumpEventQueue();
      expect(catalogue.state.recommended.map((r) => r.program), [paid]);

      owned.add({Equipment.dumbbell, Equipment.bench});
      await pumpEventQueue();
      expect(catalogue.state.recommended.map((r) => r.program), [free]);
    });

    test('a program left out of the recommendations makes room', () async {
      final other = card('pr_other', order: 3);
      cards.add([free, paid, other]);
      profile.add(const UserProfile(goal: Goal.buildMuscle));
      await pumpEventQueue();

      // Without it the goal's other program (3) leads the related one (1).
      expect(catalogue.state.recommendedWithout(free).map((r) => r.program), [
        other,
        paid,
      ]);
    });

    group('default filter', () {
      test(
        'opening the catalogue chooses the user\'s equipment type',
        () async {
          cards.add([free, paid]);
          owned.add({Equipment.dumbbell});
          await pumpEventQueue();

          catalogue.openCatalogue();

          expect(
            catalogue.state.filter,
            const CatalogueFilter(profiles: {EquipmentProfile.dumbbells}),
          );
          expect(catalogue.state.filterCount, 1);
          expect(catalogue.state.recommending, isTrue);
          expect(catalogue.state.visible, [free]);
        },
      );

      test('it is chosen again on every open', () async {
        owned.add(EquipmentProfile.fullGym.equipment);
        await pumpEventQueue();
        catalogue
          ..openCatalogue()
          ..clearFilters()
          ..toggleLevel(Level.advanced);

        catalogue.openCatalogue();

        expect(
          catalogue.state.filter,
          const CatalogueFilter(profiles: {EquipmentProfile.fullGym}),
        );
      });

      test('while the equipment is unknown, it waits for it', () async {
        catalogue.openCatalogue();
        expect(catalogue.state.filter, const CatalogueFilter());

        owned.add(const {});
        await pumpEventQueue();
        expect(
          catalogue.state.filter,
          const CatalogueFilter(profiles: {EquipmentProfile.bodyweight}),
        );
      });

      test('a filter chosen first wins over the late equipment', () async {
        catalogue
          ..openCatalogue()
          ..toggleGoal(Goal.loseFat);

        owned.add(const {});
        await pumpEventQueue();
        expect(
          catalogue.state.filter,
          const CatalogueFilter(goals: {Goal.loseFat}),
        );
      });

      test('a new equipment type moves an untouched default', () async {
        owned.add(const {Equipment.resistanceBand});
        await pumpEventQueue();
        catalogue.openCatalogue();

        owned.add(EquipmentProfile.fullGym.equipment);
        await pumpEventQueue();
        expect(
          catalogue.state.filter,
          const CatalogueFilter(profiles: {EquipmentProfile.fullGym}),
        );
        expect(catalogue.state.recommending, isTrue);

        catalogue.toggleLevel(Level.advanced);
        owned.add(const {Equipment.resistanceBand});
        await pumpEventQueue();
        expect(
          catalogue.state.filter,
          const CatalogueFilter(
            profiles: {EquipmentProfile.fullGym},
            levels: {Level.advanced},
          ),
        );
      });

      test('Clear removes it; the recommendations stay', () async {
        owned.add(const {});
        await pumpEventQueue();
        catalogue
          ..openCatalogue()
          ..clearFilters();

        expect(catalogue.state.filtering, isFalse);
        expect(catalogue.state.recommending, isTrue);
      });

      test('any other filter or a search hides the recommendations', () async {
        owned.add(const {});
        await pumpEventQueue();
        catalogue
          ..openCatalogue()
          ..toggleLevel(Level.beginner);
        expect(catalogue.state.recommending, isFalse);

        catalogue
          ..toggleLevel(Level.beginner)
          ..toggleProfile(EquipmentProfile.bands);
        expect(catalogue.state.recommending, isFalse);

        catalogue
          ..clearFilters()
          ..openCatalogue()
          ..search('push');
        expect(catalogue.state.recommending, isFalse);
      });
    });

    test(
      'fits my equipment is no filter while the equipment is unknown',
      () async {
        cards.add([free, paid]);
        catalogue.setFitsMyEquipment(true);
        await pumpEventQueue();

        expect(catalogue.state.filtering, isFalse);
        expect(catalogue.state.filterCount, 0);

        owned.add({Equipment.dumbbell, Equipment.bench});
        await pumpEventQueue();
        expect(catalogue.state.filtering, isTrue);
        expect(catalogue.state.filterCount, 1);
      },
    );

    test('follows the premium status', () async {
      expect(catalogue.state.premium, isNull);

      premiumStatus.controller.add(true);
      await pumpEventQueue();
      expect(catalogue.state.premium, isTrue);

      premiumStatus.controller.add(null);
      await pumpEventQueue();
      expect(catalogue.state.premium, isNull);
    });
  });

  group('CatalogueDetailCubit', () {
    late RecordingTelemetry telemetry;
    setUp(() => telemetry = RecordingTelemetry());

    CatalogueDetailCubit detail(String id) => CatalogueDetailCubit(
      analytics: fakeAnalytics(telemetry),
      id,
      language: 'en',
      catalogue: catalogue,
      list: list,
      exercises: exercises,
      getDays: GetCatalogueDays(catalogueRepository),
      saveProgram: SaveProgram(programRepository),
      startProgram: StartProgram(programRepository, const NoCompletedDays()),
      getCurrentUser: GetCurrentUser(auth),
      retryDelay: Duration.zero,
    );

    Future<CatalogueDetailCubit> open(
      String id, {
      bool? premium = false,
      List<Program> mine = const [],
    }) async {
      cards.add([free, paid]);
      premiumStatus.controller.add(premium);
      userPrograms.add(mine);
      await pumpEventQueue();
      final cubit = detail(id);
      addTearDown(cubit.close);
      await pumpEventQueue();
      return cubit;
    }

    test('a free program shows its days', () async {
      final cubit = await open(free.id);

      expect(cubit.state.status, CatalogueDetailStatus.ready);
      expect(cubit.state.program, free);
      expect(cubit.state.days, days);
    });

    test('waits for the card', () async {
      final cubit = detail(free.id);
      addTearDown(cubit.close);
      expect(cubit.state.status, CatalogueDetailStatus.loading);

      cards.add([free]);
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.ready);
    });

    test('a program missing from the catalogue is not found', () async {
      final cubit = await open('pr_gone');

      expect(cubit.state.status, CatalogueDetailStatus.notFound);
      expect(cubit.state.program, isNull);
    });

    test('a catalogue never loaded offline says so', () async {
      final cubit = detail(free.id);
      addTearDown(cubit.close);
      cards.addError(const NetworkFailure());
      await pumpEventQueue();

      expect(cubit.state.status, CatalogueDetailStatus.offline);
    });

    test('a premium program waits for the premium status, reading '
        'nothing', () async {
      final cubit = await open(paid.id, premium: null);

      expect(cubit.state.status, CatalogueDetailStatus.loading);
      expect(cubit.state.program, paid);
      verifyNever(() => catalogueRepository.getDays(any()));

      premiumStatus.controller.add(true);
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.ready);
      expect(cubit.state.days, days);
    });

    test('a premium program without premium is locked, its days never '
        'read', () async {
      final cubit = await open(paid.id);

      expect(cubit.state.status, CatalogueDetailStatus.locked);
      expect(cubit.state.program, paid);
      expect(cubit.state.days, isEmpty);
      verifyNever(() => catalogueRepository.getDays(any()));
    });

    test('days refused to a premium user are read again a few times, '
        'then on retry', () async {
      when(() => catalogueRepository.getDays(paid.id))
          .thenAnswer((_) async => const Err(PermissionFailure()));
      final cubit = await open(paid.id, premium: true);

      expect(cubit.state.status, CatalogueDetailStatus.unlocking);
      verify(() => catalogueRepository.getDays(paid.id)).called(4);

      when(() => catalogueRepository.getDays(paid.id))
          .thenAnswer((_) async => Ok(days));
      cubit.retry();
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.ready);
    });

    test('a free program the server refuses is a failure', () async {
      when(() => catalogueRepository.getDays(free.id))
          .thenAnswer((_) async => const Err(PermissionFailure()));
      final cubit = await open(free.id);

      expect(cubit.state.status, CatalogueDetailStatus.failure);
      verify(() => catalogueRepository.getDays(free.id)).called(1);
    });

    test('days read before the premium status changed are dropped', () async {
      final first = Completer<Result<List<ProgramDay>>>();
      final second = Completer<Result<List<ProgramDay>>>();
      final answers = [first, second];
      when(() => catalogueRepository.getDays(paid.id))
          .thenAnswer((_) => answers.removeAt(0).future);
      final cubit = await open(paid.id, premium: true);
      expect(cubit.state.status, CatalogueDetailStatus.loading);

      premiumStatus.controller.add(false);
      await pumpEventQueue();
      first.complete(Ok(days));
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.locked);

      premiumStatus.controller.add(true);
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.loading);
      second.complete(Ok(days));
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.ready);
    });

    test('getting premium, e.g. on the paywall, unlocks the days on '
        'the open page', () async {
      final cubit = await open(paid.id);
      expect(cubit.state.status, CatalogueDetailStatus.locked);

      premiumStatus.controller.add(true);
      await pumpEventQueue();

      expect(cubit.state.status, CatalogueDetailStatus.ready);
      expect(cubit.state.days, days);
      expect(cubit.state.useStatus, UseStatus.ready);
    });

    test('losing premium locks the days again', () async {
      final cubit = await open(paid.id, premium: true);
      expect(cubit.state.status, CatalogueDetailStatus.ready);

      premiumStatus.controller.add(false);
      await pumpEventQueue();

      expect(cubit.state.status, CatalogueDetailStatus.locked);
      expect(cubit.state.days, isEmpty);
    });

    test('days not cached offline say so, and a retry reads them', () async {
      when(() => catalogueRepository.getDays(free.id))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      final cubit = await open(free.id);
      expect(cubit.state.status, CatalogueDetailStatus.offline);
      expect(cubit.state.program, free);

      when(() => catalogueRepository.getDays(free.id))
          .thenAnswer((_) async => Ok(days));
      cubit.retry();
      await pumpEventQueue();

      expect(cubit.state.status, CatalogueDetailStatus.ready);
    });

    test('missing days are not found, other failures fail', () async {
      when(() => catalogueRepository.getDays(free.id))
          .thenAnswer((_) async => const Err(NotFoundFailure()));
      final missing = await open(free.id);
      expect(missing.state.status, CatalogueDetailStatus.notFound);

      when(() => catalogueRepository.getDays(free.id))
          .thenAnswer((_) async => const Err(UnknownFailure()));
      final failed = detail(free.id);
      addTearDown(failed.close);
      await pumpEventQueue();
      expect(failed.state.status, CatalogueDetailStatus.failure);
    });

    group('a copy asked for before the days can be copied', () {
      test('is made at once when they can', () async {
        final cubit = await open(free.id);

        cubit.copyOnceReady(CopyIntent.keep);
        await pumpEventQueue();

        verify(() => programRepository.createProgram('u1', any())).called(1);
        expect(cubit.state.copyStatus, CopyStatus.copied);
        expect(cubit.state.queuedCopy, isNull);
      });

      test('is made once Premium bought on the paywall unlocks the '
          'days', () async {
        final cubit = await open(paid.id);
        expect(cubit.state.status, CatalogueDetailStatus.locked);

        // The paywall closes before the premium status catches up.
        cubit.copyOnceReady(CopyIntent.keep);
        await pumpEventQueue();
        expect(cubit.state.queuedCopy, CopyIntent.keep);
        verifyNever(() => programRepository.createProgram(any(), any()));

        premiumStatus.controller.add(true);
        await pumpEventQueue();

        verify(() => programRepository.createProgram('u1', any())).called(1);
        expect(cubit.state.copyStatus, CopyStatus.copied);
        expect(cubit.state.copyIntent, CopyIntent.keep);
        expect(cubit.state.copyId, 'copy1');
        expect(cubit.state.queuedCopy, isNull);
      });

      test('waits while the server refuses the days and retries, and is '
          'made when it lets them through', () async {
        final refused = Completer<void>();
        var reads = 0;
        when(() => catalogueRepository.getDays(paid.id)).thenAnswer((_) async {
          reads++;
          if (reads == 2) await refused.future;
          return reads < 3 ? const Err(PermissionFailure()) : Ok(days);
        });
        final cubit = await open(paid.id);
        cubit.copyOnceReady(CopyIntent.keep);
        premiumStatus.controller.add(true);
        await pumpEventQueue();
        expect(cubit.state.queuedCopy, CopyIntent.keep);
        expect(cubit.state.copyStatus, CopyStatus.idle);

        refused.complete();
        await pumpEventQueue();
        expect(cubit.state.copyStatus, CopyStatus.copied);
      });

      test('fails when the server never unlocks them, and asking again '
          'reads them again', () async {
        when(() => catalogueRepository.getDays(paid.id))
            .thenAnswer((_) async => const Err(PermissionFailure()));
        final cubit = await open(paid.id);
        cubit.copyOnceReady(CopyIntent.keep);
        premiumStatus.controller.add(true);
        await pumpEventQueue();

        expect(cubit.state.status, CatalogueDetailStatus.unlocking);
        expect(cubit.state.copyStatus, CopyStatus.failed);
        expect(cubit.state.copyFailure, isA<PermissionFailure>());
        expect(cubit.state.queuedCopy, isNull);
        verify(() => catalogueRepository.getDays(paid.id)).called(4);
        verifyNever(() => programRepository.createProgram(any(), any()));

        cubit.copyHandled();
        when(() => catalogueRepository.getDays(paid.id))
            .thenAnswer((_) async => Ok(days));
        cubit.copyOnceReady(CopyIntent.keep);
        await pumpEventQueue();

        verify(() => catalogueRepository.getDays(paid.id)).called(1);
        expect(cubit.state.copyStatus, CopyStatus.copied);
      });

      test('fails offline, with a network failure', () async {
        when(() => catalogueRepository.getDays(paid.id))
            .thenAnswer((_) async => const Err(NetworkFailure()));
        final cubit = await open(paid.id);
        cubit.copyOnceReady(CopyIntent.keep);
        premiumStatus.controller.add(true);
        await pumpEventQueue();

        expect(cubit.state.status, CatalogueDetailStatus.offline);
        expect(cubit.state.copyStatus, CopyStatus.failed);
        expect(cubit.state.copyFailure, isA<NetworkFailure>());
        expect(cubit.state.queuedCopy, isNull);
      });
    });

    test('a kept copy is stored in the user\'s programs', () async {
      final cubit = await open(free.id);

      await cubit.copy(CopyIntent.keep);

      final stored =
          verify(() => programRepository.createProgram('u1', captureAny()))
                  .captured
                  .single
              as Program;
      expect(stored, free.copy(days, 'en'));
      expect(stored.origin, ProgramOrigin.catalog);
      expect(stored.sourceId, free.id);
      expect(stored.premium, isFalse);
      expect(cubit.state.copyStatus, CopyStatus.copied);
      expect(cubit.state.copyIntent, CopyIntent.keep);
      expect(cubit.state.copyId, 'copy1');
      verifyNever(() => programRepository.startProgram(any(), any()));

      cubit.copyHandled();
      expect(cubit.state.copyStatus, CopyStatus.idle);
      expect(cubit.state.copyIntent, isNull);
      expect(cubit.state.copyId, isNull);
    });

    test('a copy to start is stored, then started on the schedule', () async {
      final cubit = await open(free.id);

      await cubit.copy(CopyIntent.start, schedule: const {1: 0, 4: 1});

      verify(() => programRepository.createProgram('u1', any())).called(1);
      final active =
          verify(() => programRepository.startProgram('u1', captureAny()))
                  .captured
                  .single
              as ActiveProgram;
      expect(active.programId, 'copy1');
      expect(active.schedule, {1: 0, 4: 1});
      expect(cubit.state.copyStatus, CopyStatus.copied);
      expect(cubit.state.copyIntent, CopyIntent.start);
      expect(cubit.state.copyId, 'copy1');
      expect(telemetry.logged, [
        [
          'program_start',
          {'source': 'catalog', 'program_id': free.id, 'premium': 'false'},
        ],
      ]);
    });

    test('a copy onboarding starts is logged as onboarding\'s', () async {
      final cubit = await open(free.id);

      cubit.copyOnceReady(CopyIntent.start, schedule: const {1: 0, 4: 1});
      await pumpEventQueue();

      expect(cubit.state.copyStatus, CopyStatus.copied);
      expect(telemetry.logged, [
        [
          'program_start',
          {'source': 'onboarding', 'program_id': free.id, 'premium': 'false'},
        ],
      ]);
    });

    test('no copy is made to start without a schedule', () async {
      final cubit = await open(free.id);

      await cubit.copy(CopyIntent.start);

      expect(cubit.state.copyStatus, CopyStatus.idle);
      verifyNever(() => programRepository.createProgram(any(), any()));
    });

    test('a copy that cannot be started stays, not started', () async {
      when(() => programRepository.startProgram(any(), any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      final cubit = await open(free.id);

      await cubit.copy(CopyIntent.start, schedule: const {1: 0, 4: 1});

      verify(() => programRepository.createProgram('u1', any())).called(1);
      expect(cubit.state.copyStatus, CopyStatus.startFailed);
      expect(cubit.state.copyId, 'copy1');
      expect(cubit.state.copyFailure, isA<NetworkFailure>());
    });

    test('a copy to edit says so', () async {
      final cubit = await open(free.id);

      await cubit.copy(CopyIntent.edit);

      expect(cubit.state.copyStatus, CopyStatus.copied);
      expect(cubit.state.copyIntent, CopyIntent.edit);
      verifyNever(() => programRepository.startProgram(any(), any()));
    });

    test('a copy of a premium program is marked premium', () async {
      final cubit = await open(paid.id, premium: true);

      await cubit.copy(CopyIntent.keep);

      final stored =
          verify(() => programRepository.createProgram('u1', captureAny()))
                  .captured
                  .single
              as Program;
      expect(stored.premium, isTrue);
    });

    test('the user\'s copy is known, an own program of the same name is '
        'not', () async {
      final mine = Program(
        id: 'mine1',
        name: 'My version',
        origin: ProgramOrigin.catalog,
        sourceId: free.id,
        days: days,
      );
      final copied = await open(free.id, mine: [mine]);
      expect(copied.existingCopyId, 'mine1');

      final own = await open(
        free.id,
        mine: [program(id: 'p1', name: free.text('en').name)],
      );
      expect(own.existingCopyId, isNull);
    });

    group('requireProgramSlot', () {
      final three = [
        program(id: 'p1'),
        program(id: 'p2', name: 'B'),
        program(id: 'p3', name: 'C'),
      ];

      Future<(bool, int)> ask(
        bool? premium,
        List<Program> mine, {
        bool bought = false,
      }) async {
        final cubit = await open(free.id, premium: premium, mine: mine);
        var paywalls = 0;
        final allowed = await cubit.requireProgramSlot(() async {
          paywalls++;
          return bought;
        });
        return (allowed, paywalls);
      }

      test('counts every program the user has, copies included', () async {
        expect(await ask(false, three.take(2).toList()), (true, 0));
        expect(await ask(false, three), (false, 1));
        expect(await ask(false, three, bought: true), (true, 1));
      });
    });

    test('a program using an exercise no longer available is not '
        'copied', () async {
      when(() => catalogueRepository.getDays(free.id)).thenAnswer(
        (_) async => Ok([
          ProgramDay(items: [item('a'), item('retired')]),
        ]),
      );
      final cubit = await open(free.id);
      expect(cubit.state.useStatus, UseStatus.exercisesMissing);

      await cubit.copy(CopyIntent.keep);

      expect(cubit.state.copyStatus, CopyStatus.idle);
      verifyNever(() => programRepository.createProgram(any(), any()));
    });

    test('a copy waits for the user\'s programs', () async {
      cards.add([free]);
      premiumStatus.controller.add(false);
      await pumpEventQueue();
      final cubit = detail(free.id);
      addTearDown(cubit.close);
      await pumpEventQueue();
      expect(cubit.state.status, CatalogueDetailStatus.ready);
      expect(cubit.state.useStatus, UseStatus.waiting);

      await cubit.copy(CopyIntent.keep);
      verifyNever(() => programRepository.createProgram(any(), any()));

      userPrograms.add(const []);
      await pumpEventQueue();
      expect(cubit.state.useStatus, UseStatus.ready);
      await cubit.copy(CopyIntent.keep);
      expect(cubit.state.copyStatus, CopyStatus.copied);
    });

    test('a double tap copies once', () async {
      final cubit = await open(free.id);

      await Future.wait([
        cubit.copy(CopyIntent.keep),
        cubit.copy(CopyIntent.keep),
      ]);

      verify(() => programRepository.createProgram('u1', any())).called(1);
      expect(cubit.state.copyStatus, CopyStatus.copied);
    });

    test('a locked program cannot be copied', () async {
      final cubit = await open(paid.id);

      await cubit.copy(CopyIntent.keep);

      expect(cubit.state.copyStatus, CopyStatus.idle);
      verifyNever(() => programRepository.createProgram(any(), any()));
    });
  });
}
