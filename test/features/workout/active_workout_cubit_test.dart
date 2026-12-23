import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/calculators/domain/calculators_usecases.dart';
import 'package:get_workout/features/exercises/domain/exercise.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/domain/program_repository.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/settings/domain/settings_repository.dart';
import 'package:get_workout/features/settings/domain/settings_usecases.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/domain/effort.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/progression.dart';
import 'package:get_workout/features/workout/domain/progression_card.dart';
import 'package:get_workout/features/workout/domain/progression_step.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/domain/workout_end_notice.dart';
import 'package:get_workout/features/workout/domain/workout_usecases.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/workout_editor.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../../features/programs/fixtures.dart' show FixedPremium;
import '../../fake_time.dart';
import 'fixtures.dart';
import '../../fake_analytics.dart';
import '../../loaded_settings.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockStore extends Mock implements LocalWorkoutStore {}

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class MockProgramRepository extends Mock implements ProgramRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockEndNotice extends Mock implements WorkoutEndNotice {}

class MockProgramListCubit extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class MockCatalogueCubit extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

void main() {
  const alice = AuthUser(id: 'u1', isAnonymous: true);
  const bob = AuthUser(id: 'u2', email: 'b@b.co');
  final now = DateTime(2026, 11, 11, 18);
  final end = now.add(const Duration(minutes: 45));
  final squat = move('squat', name: 'Back Squat');
  final bench = move('bench');
  final plank = move('plank', type: LoggingType.duration);
  final legs = Program(
    id: 'p1',
    name: 'Legs',
    days: [
      ProgramDay(
        items: [item('squat', sets: 2, targetKg: 100, repMin: 5), item('gone')],
      ),
      ProgramDay(items: [item('bench')]),
    ],
  );
  final active = ActiveProgram(
    programId: 'p1',
    // Wednesday's first day, then Monday's second.
    schedule: const {1: 1, 3: 0},
    nextDayIndex: 0,
    nextDate: CalendarDate(2026, 11, 11),
    startedAt: DateTime(2026, 11, 1),
  );
  const userSettings = UserSettings(
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
    restTimer: RestTimerSettings(defaultS: 75),
    warmups: WarmupSettings(scheme: WarmupScheme.off),
  );
  final saved = workout('w0', [
    exercise('squat', [lift(100, 5)]),
  ]);

  late AuthUsers users;
  late MockStore store;
  late MockWorkoutRepository repository;
  late MockProgramRepository programRepository;
  late MockProgramListCubit programs;
  late Map<String, StreamController<ExerciseStats?>> stats;
  late StreamController<ExerciseCatalogueState> catalogueStates;
  late ExerciseCatalogueState catalogueState;
  late StreamController<UserSettings> settings;
  late MockEndNotice endNotice;
  late RecordingTelemetry telemetry;
  var clock = now;
  bool? premium = true;
  late List<(String, double?)> pickedSteps;
  var stepFails = false;
  const retryDelay = Duration(milliseconds: 10);

  setUpAll(() {
    registerFallbackValue(saved);
    registerFallbackValue(UserSettings.defaultsFor(null));
    registerFallbackValue(<String, ExerciseStats>{});
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(active);
    registerFallbackValue(const Program(name: 'x', days: []));
    registerFallbackValue(const LocalWorkouts());
  });

  setUp(() {
    clock = now;
    premium = true;
    pickedSteps = [];
    stepFails = false;
    telemetry = RecordingTelemetry();
    users = AuthUsers();
    store = MockStore();
    repository = MockWorkoutRepository();
    programRepository = MockProgramRepository();
    programs = MockProgramListCubit();
    stats = {};
    catalogueStates = StreamController<ExerciseCatalogueState>.broadcast();
    catalogueState = CatalogueReady([squat, bench, plank]);
    settings = StreamController<UserSettings>.broadcast();
    endNotice = MockEndNotice();
    when(
      () => endNotice.schedule(
        any(),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(endNotice.cancel).thenAnswer((_) async => const Ok(null));
    when(() => store.load(any()))
        .thenAnswer((_) async => const Ok(LocalWorkouts()));
    when(() => store.save(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.newWorkoutId(any())).thenReturn('w1');
    when(() => repository.isStored(any(), any()))
        .thenAnswer((_) async => const Ok(true));
    when(() => repository.workoutsWith(any(), any()))
        .thenAnswer((_) async => const Ok((workouts: [], complete: true)));
    when(() => repository.saveStats(any(), any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.watchStats(any(), any())).thenAnswer(
      (call) => stats
          .putIfAbsent(
            call.positionalArguments[1] as String,
            StreamController<ExerciseStats?>.broadcast,
          )
          .stream,
    );
    when(() => repository.getStats(any(), any()))
        .thenAnswer((_) async => const Ok({}));
    when(() => repository.programWorkouts(any(), any()))
        .thenAnswer((_) async => const Ok([]));
    when(() => repository.hasWorkouts(any()))
        .thenAnswer((_) async => const Ok(true));
    when(() => repository.countWorkouts(any(), before: any(named: 'before')))
        .thenAnswer((_) async => const Ok(4));
    when(
      () => repository.saveWorkout(
        any(),
        any(),
        any(),
        advance: any(named: 'advance'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => programs.state).thenReturn(
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: [legs],
        active: active,
      ),
    );
  });

  tearDown(() async {
    await users.close();
    await catalogueStates.close();
    await settings.close();
  });

  late SettingsCubit settingsCubit;

  ActiveWorkoutCubit build() {
    final auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    final catalogue = MockCatalogueCubit();
    when(() => catalogue.state).thenAnswer((_) => catalogueState);
    when(() => catalogue.stream).thenAnswer((_) => catalogueStates.stream);
    final settingsRepository = MockSettingsRepository();
    when(() => settingsRepository.watchSettings(any()))
        .thenAnswer((_) => settings.stream);
    when(
      () => settingsRepository.saveSettings(
        any(),
        any(),
        from: any(named: 'from'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => settingsRepository.saveProgressionStep(any(), any(), any()))
        .thenAnswer((call) async {
          pickedSteps.add((
            call.positionalArguments[1] as String,
            call.positionalArguments[2] as double?,
          ));
          return stepFails
              ? const Err<void>(UnknownFailure('refused'))
              : const Ok<void>(null);
        });
    return ActiveWorkoutCubit(
      analytics: fakeAnalytics(telemetry),
      watchAuthUser: WatchAuthUser(auth),
      loadLocal: LoadLocalWorkouts(store),
      keepLocal: KeepLocalWorkouts(store),
      newWorkoutId: NewWorkoutId(repository),
      watchStats: WatchExerciseStats(repository),
      finishWorkout: FinishWorkout(repository, clock: () => clock),
      scheduleEndNotice: ScheduleWorkoutEndNotice(endNotice),
      cancelEndNotice: CancelWorkoutEndNotice(endNotice),
      endText: (workout, lastSetAt) => (
        title: lastSetAt == null ? 'removed' : 'ended',
        body: '${lastSetAt?.difference(workout.startedAt).inMinutes}',
      ),
      confirmStored: ConfirmStoredWorkout(repository),
      rebuildStats: RebuildExerciseStats(repository),
      saveAsProgram: SaveWorkoutAsProgram(SaveProgram(programRepository)),
      updateProgramDay: UpdateProgramDay(SaveProgram(programRepository)),
      programs: programs,
      catalogue: catalogue,
      settingsCubit: settingsCubit = settingsOver(settingsRepository, auth),
      saveStep: SaveProgressionStep(settingsRepository),
      watchPremium: WatchPremium(FixedPremium(premium)),
      loadPlates: const LoadPlates(),
      clock: () => clock,
      retryDelay: retryDelay,
    );
  }

  /// A cubit signed in as [user] with [local] kept, settled.
  /// Without [warmups], settings arrive as the defaults but with no
  /// automatic warm-ups, so sets stay where the tests put them.
  Future<ActiveWorkoutCubit> signedIn({
    AuthUser user = alice,
    Workout? draft,
    LocalWorkouts? local,
    bool warmups = false,
    WarmupSettings warmupSettings = const WarmupSettings(),
    WeightUnit unit = WeightUnit.kg,
    ProgressionMode progression = ProgressionMode.suggest,
    Map<String, double> steps = const {},
    bool settingsArrive = true,
  }) async {
    when(() => store.load(user.id))
        .thenAnswer((_) async => Ok(local ?? LocalWorkouts(draft: draft)));
    final cubit = build();
    users.add(user);
    await pumpEventQueue();
    if (!settingsArrive) return cubit;
    settings.add(
      UserSettings(
        weightUnit: unit,
        lengthUnit: LengthUnit.cm,
        progression: progression,
        progressionSteps: steps,
        warmups: warmups
            ? warmupSettings
            : const WarmupSettings(scheme: WarmupScheme.off),
      ),
    );
    await pumpEventQueue();
    return cubit;
  }

  LocalWorkouts keptLocal() =>
      verify(() => store.save('u1', captureAny())).captured.last
          as LocalWorkouts;

  Workout? kept() => keptLocal().draft;

  group('recovery and users', () {
    test('restores the user\'s workout in progress', () async {
      final cubit = await signedIn(draft: saved);
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.workout, saved);
      await cubit.close();
    });

    test('without one there is none', () async {
      final cubit = await signedIn();
      expect(cubit.state.status, WorkoutStatus.none);
      await cubit.close();
    });

    test('another user never sees the previous one\'s workout', () async {
      final cubit = await signedIn(draft: saved);
      final load = Completer<Result<LocalWorkouts>>();
      when(() => store.load('u2')).thenAnswer((_) => load.future);
      users.add(bob);
      await pumpEventQueue();
      expect(cubit.state, const ActiveWorkoutState(premium: true));
      load.complete(const Ok(LocalWorkouts()));
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.workout, isNull);
      await cubit.close();
    });

    test('a load finishing after a user change is ignored', () async {
      final slow = Completer<Result<LocalWorkouts>>();
      when(() => store.load('u1')).thenAnswer((_) => slow.future);
      final cubit = build();
      users.add(alice);
      await pumpEventQueue();
      users.add(bob);
      await pumpEventQueue();
      slow.complete(Ok(LocalWorkouts(draft: saved)));
      await pumpEventQueue();
      expect(cubit.state.workout, isNull);
      expect(cubit.state.status, WorkoutStatus.none);
      await cubit.close();
    });

    test('unreadable kept workouts are reported, then kept anew', () async {
      when(() => store.load('u1'))
          .thenAnswer((_) async => const Err(UnknownFailure('set aside')));
      final cubit = build();
      users.add(alice);
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.localUnreadable, isTrue);
      cubit.localUnreadableShown();
      expect(cubit.state.localUnreadable, isFalse);
      expect(cubit.startWith(squat, 'Workout', 'en'), isTrue);
      await pumpEventQueue();
      expect(kept()!.name, 'Workout');
      await cubit.close();
    });

    test('signing out leaves no workout', () async {
      final cubit = await signedIn(draft: saved);
      users.add(null);
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.workout, isNull);
      await cubit.close();
    });

    test('a user let go of keeps nothing more, until resumed', () async {
      final cubit = await signedIn(draft: saved);
      await cubit.releaseUser('u1');
      expect(cubit.state.status, WorkoutStatus.none);
      // No user is followed, so nothing can start or be kept.
      expect(cubit.startFree('Workout'), isFalse);
      await pumpEventQueue();
      verifyNever(() => store.save('u1', any()));

      await cubit.resumeUser();
      expect(cubit.state.workout, saved);
      await cubit.close();
    });

    test(
      'letting go of another user than the one followed does nothing',
      () async {
        final cubit = await signedIn(draft: saved);
        await cubit.releaseUser('u2');
        expect(cubit.state.workout, saved);
        await cubit.close();
      },
    );
  });

  group('start', () {
    test('a free workout is in progress only while it has exercises', () async {
      final cubit = await signedIn();
      expect(cubit.startFree('Workout'), isTrue);
      final empty = Workout(id: 'w1', startedAt: now, name: 'Workout');
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.workout, empty);
      expect(cubit.state.inProgress, isFalse);
      await pumpEventQueue();
      expect(kept(), isNull);

      cubit.addExercises([squat], 'en');
      expect(cubit.state.inProgress, isTrue);
      await pumpEventQueue();
      expect(kept()!.exerciseIds, ['squat']);

      // Empty again: no exercise, so nothing logged either.
      cubit.removeExercise(0);
      expect(cubit.state.inProgress, isFalse);
      await pumpEventQueue();
      expect(kept(), isNull);
      await cubit.close();
    });

    test('starts are logged with where they came from', () async {
      final cubit = await signedIn();
      cubit.startFree('Workout');
      await cubit.leave();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      // Leaving an empty one is not the user discarding it; this is.
      await cubit.discard();
      await pumpEventQueue();
      expect(telemetry.logged, [
        [
          'workout_start',
          {'source': 'free'},
        ],
        [
          'workout_start',
          {'source': 'program'},
        ],
        ['workout_discard', <String, Object>{}],
      ]);
      await cubit.close();
    });

    test('a program day is in progress at once', () async {
      final cubit = await signedIn();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      expect(cubit.state.inProgress, isTrue);
      await pumpEventQueue();
      expect(kept()!.exerciseIds, ['squat']);
      await cubit.close();
    });

    test('leaving an empty workout ends it, never kept or stored', () async {
      final cubit = await signedIn();
      cubit.startFree('Workout');
      await cubit.leave();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.workout, isNull);
      await pumpEventQueue();
      for (final local in verify(
        () => store.save('u1', captureAny()),
      ).captured.cast<LocalWorkouts>()) {
        expect(local.draft, isNull);
      }
      verifyNever(
        () => repository.saveWorkout(
          any(),
          any(),
          any(),
          advance: any(named: 'advance'),
        ),
      );
      await cubit.close();
    });

    test('leaving a workout in progress keeps it', () async {
      final cubit = await signedIn(draft: saved);
      await cubit.leave();
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.workout, saved);
      await cubit.close();
    });

    test('an empty workout never blocks starting another', () async {
      final cubit = await signedIn();
      when(() => repository.newWorkoutId(any())).thenReturn('w2');
      cubit.startFree('Workout');
      when(() => repository.newWorkoutId(any())).thenReturn('w3');
      expect(
        await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en'),
        (started: true, skipped: 1),
      );
      expect(cubit.state.workout!.id, 'w3');
      expect(cubit.state.inProgress, isTrue);
      await cubit.close();
    });

    test('an empty workout kept by an older version is none', () async {
      final cubit = await signedIn(
        draft: Workout(id: 'w0', startedAt: now, name: 'Workout'),
      );
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.workout, isNull);
      expect(cubit.startFree('Workout'), isTrue);
      await cubit.close();
    });

    test('a program day takes its available exercises as goals', () async {
      final cubit = await signedIn();
      expect(
        await cubit.startProgramDay(
          legs,
          0,
          name: 'Legs · Day 1',
          language: 'en',
        ),
        (started: true, skipped: 1),
      );
      final workout = cubit.state.workout!;
      expect(workout.programId, 'p1');
      expect(workout.dayIndex, 0);
      expect(workout.exercises.single.name, 'Back Squat');
      expect(workout.exercises.single.sets, hasLength(2));
      await cubit.close();
    });

    group('a premium copy', () {
      final paid = Program(
        id: 'p9',
        name: 'Paid',
        premium: true,
        days: [
          ProgramDay(items: [item('squat')]),
        ],
      );

      ProgramListState listWith(bool? premium) => ProgramListState(
        status: ProgramListStatus.ready,
        programs: [paid],
        premium: premium,
      );

      Future<WorkoutStart> start(ActiveWorkoutCubit cubit) =>
          cubit.startProgramDay(paid, 0, name: 'Paid', language: 'en');

      test('starts with premium', () async {
        when(() => programs.state).thenReturn(listWith(true));
        final cubit = await signedIn();
        expect(cubit.access(paid), ProgramAccess.open);
        expect((await start(cubit)).started, isTrue);
        await cubit.close();
      });

      test('does not start without premium', () async {
        when(() => programs.state).thenReturn(listWith(false));
        when(() => programs.stream).thenAnswer((_) => const Stream.empty());
        final cubit = await signedIn();
        expect(cubit.access(paid), ProgramAccess.locked);
        expect(await start(cubit), (started: false, skipped: 0));
        expect(cubit.state.workout, isNull);
        await cubit.close();
      });

      test('waits for premium, e.g. right after the paywall', () async {
        final lists = StreamController<ProgramListState>.broadcast();
        addTearDown(lists.close);
        when(() => programs.state).thenReturn(listWith(null));
        when(() => programs.stream).thenAnswer((_) => lists.stream);
        final cubit = await signedIn();
        expect(cubit.access(paid), ProgramAccess.waiting);

        final starting = start(cubit);
        await pumpEventQueue();
        expect(cubit.state.workout, isNull);
        when(() => programs.state).thenReturn(listWith(true));
        lists.add(listWith(true));

        expect((await starting).started, isTrue);
        await cubit.close();
      });

      test('an own program is never gated', () async {
        when(() => programs.state).thenReturn(listWith(false));
        final cubit = await signedIn();
        expect(cubit.access(legs), ProgramAccess.open);
        expect(
          (await cubit.startProgramDay(
            legs,
            1,
            name: 'Legs',
            language: 'en',
          )).started,
          isTrue,
        );
        await cubit.close();
      });

      test('one in progress can still be finished without premium', () async {
        when(() => programs.state).thenReturn(listWith(false));
        final cubit = await signedIn(
          draft: Workout(
            id: 'w1',
            startedAt: now,
            programId: 'p9',
            dayIndex: 0,
            name: 'Paid',
            exercises: [
              exercise('squat', [lift(100, 5)]),
            ],
          ),
        );
        await cubit.finish();
        verify(
          () => repository.saveWorkout(
            'u1',
            any(),
            any(),
            advance: any(named: 'advance'),
          ),
        ).called(1);
        await cubit.close();
      });
    });

    test('only one workout at a time', () async {
      final cubit = await signedIn(draft: saved);
      expect(cubit.startFree('Workout'), isFalse);
      expect(cubit.state.workout, saved);
      await cubit.close();
    });

    test('a day without available exercises does not start', () async {
      final cubit = await signedIn();
      final gone = Program(
        id: 'p2',
        name: 'Gone',
        days: [
          ProgramDay(items: [item('gone')]),
        ],
      );
      expect(
        await cubit.startProgramDay(gone, 0, name: 'Gone', language: 'en'),
        (started: false, skipped: 0),
      );
      expect(cubit.state.status, WorkoutStatus.none);
      await cubit.close();
    });

    test('a custom exercise is waited for, not dropped', () async {
      final mine = Exercise.custom(
        id: '${Exercise.customIdPrefix}1',
        name: 'My Row',
        loggingType: LoggingType.weightReps,
        mainMuscles: const [Muscle.lat],
      );
      final day = Program(
        id: 'p3',
        name: 'Mine',
        days: [
          ProgramDay(items: [item('squat'), item(mine.id)]),
        ],
      );
      catalogueState = CatalogueReady([squat], customLoaded: false);
      final cubit = await signedIn();
      final start = cubit.startProgramDay(day, 0, name: 'Mine', language: 'en');
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      catalogueState = CatalogueReady([squat, mine]);
      catalogueStates.add(catalogueState);
      expect(await start, (started: true, skipped: 0));
      expect(cubit.state.workout!.exercises.map((e) => e.name), [
        'Back Squat',
        'My Row',
      ]);
      await cubit.close();
    });

    test('an exercise starts a workout or joins the one going', () async {
      final cubit = await signedIn();
      expect(cubit.startWith(bench, 'Workout', 'en'), isTrue);
      expect(cubit.state.workout!.exercises.single.exerciseId, 'bench');
      expect(cubit.addExercises([squat], 'en'), isTrue);
      expect(cubit.state.workout!.exercises, hasLength(2));
      await cubit.close();
    });
  });

  group('automatic warm-ups', () {
    Future<ActiveWorkoutCubit> warmedSquat({
      WeightUnit unit = WeightUnit.kg,
    }) async {
      final cubit = await signedIn(warmups: true, unit: unit);
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    List<SetType> types(ActiveWorkoutCubit cubit, int exercise) => [
      for (final s in cubit.state.workout!.exercises[exercise].sets) s.type,
    ];

    test('a program day starts with two before the working sets', () async {
      final cubit = await warmedSquat();
      expect(types(cubit, 0), [
        SetType.warmup,
        SetType.warmup,
        SetType.normal,
        SetType.normal,
      ]);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      await cubit.close();
    });

    test('they suggest a ramp to the first working set', () async {
      final cubit = await warmedSquat();
      // The goal's 100 kg.
      expect(cubit.state.suggestion((exercise: 0, set: 0)), (
        weightKg: 50.0,
        reps: 8,
        durationS: null,
      ));
      expect(cubit.state.suggestion((exercise: 0, set: 1)).weightKg, 75);
      // Typing the working weight moves them; ticking stores them.
      cubit.setWeight((exercise: 0, set: 2), '120', WeightUnit.kg);
      expect(cubit.state.suggestion((exercise: 0, set: 1)).weightKg, 90);
      cubit.toggleDone((exercise: 0, set: 0));
      final done = cubit.state.workout!.exercises[0].sets[0];
      expect((done.weightKg, done.reps, done.done), (60, 8, true));
      await cubit.close();
    });

    test('in pounds they round to 5 lb', () async {
      final cubit = await warmedSquat(unit: WeightUnit.lb);
      cubit.setWeight((exercise: 0, set: 2), '225', WeightUnit.lb);
      final kg = cubit.state.suggestion((exercise: 0, set: 0)).weightKg!;
      expect(WeightUnit.lb.fromKg(kg), closeTo(115, 1e-9));
      await cubit.close();
    });

    test('exercises added or swapped in get them, timed ones not', () async {
      final cubit = await warmedSquat();
      cubit.addExercises([bench, plank], 'en');
      expect(types(cubit, 1), [SetType.warmup, SetType.warmup, SetType.normal]);
      expect(types(cubit, 2), [SetType.normal]);
      cubit
        ..selectSet((exercise: 2, set: 0))
        ..swapExercise(2, bench, 'en');
      expect(types(cubit, 2), [SetType.warmup, SetType.warmup, SetType.normal]);
      expect(cubit.state.selection, (exercise: 2, set: 0));
      await cubit.close();
    });

    test('none for an exercise swapped after a done set', () async {
      final cubit = await signedIn(warmups: true);
      cubit
        ..startFree('Workout')
        ..addExercises([plank], 'en')
        ..setDuration((exercise: 0, set: 0), '30')
        ..toggleDone((exercise: 0, set: 0))
        ..swapExercise(0, bench, 'en');
      expect(cubit.state.workout!.exercises.map((e) => e.exerciseId), [
        'plank',
        'bench',
      ]);
      expect(types(cubit, 1), [SetType.normal]);
      expect(cubit.state.selection, (exercise: 1, set: 0));
      await cubit.close();
    });

    group('a full workout', () {
      Future<ActiveWorkoutCubit> full({required bool done}) => signedIn(
        draft: workout('w1', [
          exercise('squat', [lift(100, 5, done: done), const WorkoutSet()]),
          for (var i = 1; i < WorkoutLimits.maxExercises; i++)
            exercise('bench', [lift(60, 5)]),
        ], startedAt: now),
      );

      test('refuses a swap that would keep the done sets as one more '
          'exercise, and still finishes', () async {
        final cubit = await full(done: true);
        final before = cubit.state.workout;
        expect(cubit.swapExercise(0, plank, 'en'), isFalse);
        expect(cubit.state.workout, before);
        await cubit.finish();
        expect(cubit.state.status, WorkoutStatus.finished);
        await cubit.close();
      });

      test('kept with more than fit, takes no other exercise', () async {
        final cubit = await signedIn(
          draft: workout('w1', [
            for (var i = 0; i <= WorkoutLimits.maxExercises; i++)
              exercise('bench', [lift(60, 5)]),
          ], startedAt: now),
        );
        expect(cubit.addExercises([squat], 'en'), isFalse);
        expect(
          cubit.state.workout!.exercises,
          hasLength(WorkoutLimits.maxExercises + 1),
        );
        await cubit.close();
      });

      test('swaps an exercise with no set done', () async {
        final cubit = await full(done: false);
        expect(cubit.swapExercise(0, plank, 'en'), isTrue);
        expect(cubit.state.workout!.exercises.first.exerciseId, 'plank');
        expect(
          cubit.state.workout!.exercises,
          hasLength(WorkoutLimits.maxExercises),
        );
        await cubit.close();
      });
    });

    test('an empty workout started with an exercise gets them', () async {
      final cubit = await signedIn(warmups: true);
      cubit.startWith(bench, 'Workout', 'en');
      expect(types(cubit, 0), [SetType.warmup, SetType.warmup, SetType.normal]);
      await cubit.close();
    });

    test('they are noted as added, for their tip', () async {
      final cubit = await warmedSquat();
      expect(cubit.state.warmupsAdded, isTrue);
      await cubit.discard();
      settings.add(userSettings);
      await pumpEventQueue();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      expect(cubit.state.warmupsAdded, isFalse);
      await cubit.close();
    });

    test('a program day waits for settings arriving late', () async {
      final cubit = await signedIn(settingsArrive: false);
      expect(cubit.state.weightUnit, isNull);
      final started = cubit.startProgramDay(
        legs,
        0,
        name: 'Legs',
        language: 'en',
      );
      await pumpEventQueue();
      settings.add(
        const UserSettings(
          weightUnit: WeightUnit.lb,
          lengthUnit: LengthUnit.cm,
        ),
      );
      expect((await started).started, isTrue);
      expect(types(cubit, 0).take(2), [SetType.warmup, SetType.warmup]);
      expect(cubit.state.weightUnit, WeightUnit.lb);
      await cubit.close();
    });

    test('settings that cannot be read add none', () async {
      final cubit = await signedIn(settingsArrive: false);
      // Before they arrive, an added exercise gets none, and nothing is
      // rounded in a unit not known yet.
      cubit
        ..startFree('Workout')
        ..addExercises([bench], 'en');
      expect(types(cubit, 0), [SetType.normal]);
      await cubit.discard();
      final started = cubit.startProgramDay(
        legs,
        0,
        name: 'Legs',
        language: 'en',
      );
      await pumpEventQueue();
      settings.addError(const PermissionFailure());
      expect((await started).started, isTrue);
      expect(types(cubit, 0), [SetType.normal, SetType.normal]);
      await cubit.close();
    });

    test('a ramp needs the unit: none before settings arrive', () async {
      final cubit = await signedIn(settingsArrive: false);
      cubit.startFree('Workout');
      // A warm-up added by hand, before a 100 kg set.
      cubit
        ..addExercises([bench], 'en')
        ..setWeight((exercise: 0, set: 0), '100', WeightUnit.kg)
        ..addSet(0, SetType.warmup);
      expect(cubit.state.suggestion((exercise: 0, set: 0)).weightKg, isNull);
      await cubit.close();
    });

    test('swapped to a timed exercise, untouched warm-ups go', () async {
      final cubit = await warmedSquat();
      cubit
        ..setWeight((exercise: 0, set: 1), '60', WeightUnit.kg)
        ..swapExercise(0, plank, 'en');
      // The warm-up typed into stays, as an empty set of the new type.
      expect(types(cubit, 0), [SetType.warmup, SetType.normal, SetType.normal]);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      await cubit.close();
    });

    test('a swap is judged against the exercises before it', () async {
      final fly = move('fly');
      final row = move('row', muscles: const [Muscle.lat]);
      final cubit = await signedIn(
        warmups: true,
        warmupSettings: const WarmupSettings(scope: WarmupScope.firstPerMuscle),
      );
      cubit
        ..startFree('Workout')
        ..addExercises([squat, row], 'en');
      expect(types(cubit, 1).first, SetType.warmup);
      // Its untouched warm-ups go when the rule refuses them (the fixtures
      // all work the quads, which the squat warmed up).
      cubit.swapExercise(1, fly, 'en');
      expect(types(cubit, 1), [SetType.normal]);
      // And come when it grants them.
      cubit.swapExercise(1, row, 'en');
      expect(types(cubit, 1), [SetType.warmup, SetType.warmup, SetType.normal]);
      await cubit.close();
    });

    test('the scheme and scope chosen decide them', () async {
      final cubit = await signedIn(
        warmups: true,
        warmupSettings: const WarmupSettings(
          scheme: WarmupScheme.full,
          scope: WarmupScope.firstPerMuscle,
        ),
      );
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      expect(types(cubit, 0).where((t) => t == SetType.warmup), hasLength(3));
      // The fixtures all work the quads, which the squat warmed up.
      cubit.addExercises([squat, bench], 'en');
      expect(types(cubit, 1), [SetType.normal]);
      expect(types(cubit, 2), [SetType.normal]);
      await cubit.close();
    });

    test('turned off, none are added', () async {
      final cubit = await signedIn();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      cubit.addExercises([bench], 'en');
      expect(types(cubit, 0), [SetType.normal, SetType.normal]);
      expect(types(cubit, 1), [SetType.normal]);
      await cubit.close();
    });
  });

  group('effort', () {
    const first = (exercise: 0, set: 0);
    const second = (exercise: 0, set: 1);
    const noRest = UserSettings(
      weightUnit: WeightUnit.kg,
      lengthUnit: LengthUnit.cm,
      restTimer: RestTimerSettings(enabled: false),
      warmups: WarmupSettings(scheme: WarmupScheme.off),
    );

    /// A workout of [legs] (its squat rests 90 s), its rest timer on or off.
    Future<ActiveWorkoutCubit> withSquat({
      bool warmups = false,
      bool rests = true,
    }) async {
      final cubit = await signedIn(warmups: warmups);
      if (!rests) {
        settings.add(noRest);
        await pumpEventQueue();
      }
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    /// A squat of two sets, then a bench of two, values entered, nothing
    /// done; as a superset with [group].
    Future<ActiveWorkoutCubit> twoLifts({
      bool rests = true,
      String? group,
    }) async {
      final cubit = await signedIn(
        draft: workout('w1', [
          for (final id in ['squat', 'bench'])
            exercise(id, [
              lift(60, 8, done: false),
              lift(60, 8, done: false),
            ], group: group),
        ], startedAt: now),
      );
      if (!rests) {
        settings.add(noRest);
        await pumpEventQueue();
      }
      return cubit;
    }

    const benchFirst = (exercise: 1, set: 0);
    const benchSecond = (exercise: 1, set: 1);
    SetRef? asked(ActiveWorkoutCubit cubit, int exercise) =>
        cubit.state.askedSet(exercise);
    WorkoutSet setAt(ActiveWorkoutCubit cubit, SetRef ref) =>
        cubit.state.workout!.exercises[ref.exercise].sets[ref.set];

    test('is asked once, after the last working set', () async {
      final cubit = await twoLifts();
      cubit.toggleDone(first);
      expect(cubit.state.asking, isEmpty);
      expect(cubit.state.questionRef, isNull);
      cubit.toggleDone(second);
      expect(asked(cubit, 0), second);
      expect(cubit.state.questionRef, second);
      expect(cubit.state.selection, benchFirst);
      await cubit.close();
    });

    test('is asked when the last one done is not the last in order', () async {
      final cubit = await twoLifts();
      cubit.toggleDone(second);
      expect(cubit.state.asking, isEmpty);
      cubit.toggleDone(first);
      expect(asked(cubit, 0), second);
      await cubit.close();
    });

    test('nothing is asked with the question turned off', () async {
      final cubit = await twoLifts(rests: false);
      settings.add(noRest.copyWith(askEffort: false));
      await pumpEventQueue();
      cubit
        ..toggleDone(first)
        ..toggleDone(second);
      expect(cubit.state.asking, isEmpty);
      expect(cubit.state.questionRef, isNull);
      expect(cubit.state.selection, benchFirst);
      await cubit.close();
    });

    test('turning the question off takes back the one asked', () async {
      final cubit = await twoLifts(rests: false);
      cubit
        ..toggleDone(first)
        ..toggleDone(second);
      settings.add(noRest.copyWith(askEffort: false));
      await pumpEventQueue();
      expect(cubit.state.asking, isEmpty);
      await cubit.close();
    });

    test('a warm-up ends no exercise', () async {
      final cubit = await signedIn(
        draft: workout('w1', [
          exercise('squat', [
            lift(20, 8, type: SetType.warmup, done: false),
            lift(60, 8),
          ]),
          exercise('bench', [lift(20, 8, type: SetType.warmup, done: false)]),
        ], startedAt: now),
      );
      cubit
        ..toggleDone(first)
        ..toggleDone(benchFirst);
      expect(cubit.state.asking, isEmpty);
      await cubit.close();
    });

    test('the answer lands on the last working set alone and leaves the '
        'question', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..setEffort(second, const EffortStep.reserve(2));
      expect((setAt(cubit, first).rir, setAt(cubit, second).rir), (null, 2));
      expect(asked(cubit, 0), second);
      expect(cubit.state.questionRef, isNull);
      expect(cubit.state.rest, isNotNull);
      expect(cubit.state.entryWaitsForRest, isTrue);
      // Clearing it does not bring the bar's question back.
      cubit.setEffort(second, null);
      expect(setAt(cubit, second).hasEffort, isFalse);
      expect(cubit.state.questionRef, isNull);
      await cubit.close();
    });

    test('it stays until the next exercise is finished', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..selectSet(first)
        ..openExercise(1)
        ..pageOpened()
        ..toggleDone(benchFirst);
      expect(asked(cubit, 0), second);
      cubit.toggleDone(benchSecond);
      expect(asked(cubit, 0), isNull);
      expect(asked(cubit, 1), benchSecond);
      await cubit.close();
    });

    test('a set added is asked about once it is done', () async {
      final cubit = await twoLifts();
      const third = (exercise: 0, set: 2);
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..setEffort(second, const EffortStep.reserve(2))
        ..addSet(0, SetType.normal);
      expect(asked(cubit, 0), isNull);
      cubit
        ..setWeight(third, '60', WeightUnit.kg)
        ..setReps(third, '8')
        ..toggleDone(third);
      expect(asked(cubit, 0), third);
      expect(cubit.state.questionRef, third);
      expect(setAt(cubit, second).rir, 2);
      await cubit.close();
    });

    test('unticking a set hides it until that set is done again', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..setEffort(second, const EffortStep.reserve(1))
        ..toggleDone(first);
      expect(asked(cubit, 0), isNull);
      cubit.toggleDone(first);
      expect(asked(cubit, 0), second);
      // Answered already, so the bar does not ask again.
      expect(cubit.state.questionRef, isNull);
      expect(setAt(cubit, second).rir, 1);
      expect(cubit.state.rest?.after, first);
      await cubit.close();
    });

    test('it follows its set and its exercise', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..addSet(0, SetType.warmup);
      expect(asked(cubit, 0), (exercise: 0, set: 2));
      expect(cubit.state.questionRef, isNull);
      cubit.moveExercise(0, 1);
      expect(cubit.state.asking, [1]);
      expect(asked(cubit, 1), (exercise: 1, set: 2));
      cubit.removeExercise(0);
      expect(asked(cubit, 0), (exercise: 0, set: 2));
      cubit.removeExercise(0);
      expect(cubit.state.asking, isEmpty);
      await cubit.close();
    });

    test('an exercise whose undone set is removed is asked, not in the '
        'bar', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..removeSet(second);
      expect(asked(cubit, 0), first);
      expect(cubit.state.panelAsks, isFalse);
      expect(cubit.state.questionRef, isNull);
      await cubit.close();
    });

    test('one left with an undone set is not asked', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(benchFirst)
        ..toggleDone(benchSecond);
      expect(cubit.state.asking, [1]);
      await cubit.close();
    });

    test('a superset is asked once its last undone set or the partner that '
        'had it is removed', () async {
      final cubit = await twoLifts(group: 'A');
      cubit
        ..toggleDone(first)
        ..toggleDone(benchFirst)
        ..toggleDone(second)
        ..removeSet(benchSecond);
      expect((asked(cubit, 0), asked(cubit, 1)), (second, benchFirst));
      await cubit.close();

      final other = await twoLifts(group: 'A');
      other
        ..toggleDone(benchFirst)
        ..toggleDone(benchSecond);
      expect(other.state.asking, isEmpty);
      other.removeExercise(0);
      expect(asked(other, 0), second);
      await other.close();
    });

    test('making the last undone set a warm-up asks, not in the bar', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..setType(second, SetType.warmup);
      expect(cubit.state.asking, [0]);
      expect(asked(cubit, 0), second);
      expect(cubit.state.panelAsks, isFalse);
      await cubit.close();
    });

    test('ungrouping asks the finished exercise that waited for its '
        'partner', () async {
      final cubit = await twoLifts(group: 'A');
      cubit
        ..toggleDone(first)
        ..toggleDone(second);
      expect(cubit.state.asking, isEmpty);
      cubit.ungroup(0);
      expect(cubit.state.asking, [0]);
      expect(cubit.state.panelAsks, isFalse);
      await cubit.close();
    });

    test('the done part of a swapped exercise is asked', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..swapExercise(0, plank, 'en');
      expect(cubit.state.asking, [0]);
      expect(asked(cubit, 0), first);
      await cubit.close();

      // In a superset it leaves the group, to before it.
      final grouped = await twoLifts(group: 'A');
      grouped
        ..toggleDone(benchFirst)
        ..swapExercise(1, plank, 'en');
      expect(grouped.state.workout!.exercises.map((e) => e.exerciseId), [
        'bench',
        'squat',
        'plank',
      ]);
      expect(grouped.state.asking, [0]);
      await grouped.close();
    });

    test('correcting a rated exercise leaves the open question', () async {
      final cubit = await twoLifts();
      cubit
        ..toggleDone(first)
        ..toggleDone(second)
        ..setEffort(second, const EffortStep.reserve(2))
        ..toggleDone(benchFirst)
        ..toggleDone(benchSecond)
        ..toggleDone(first)
        ..toggleDone(first);
      expect(asked(cubit, 1), benchSecond);
      expect(asked(cubit, 0), isNull);
      await cubit.close();
    });

    test('a superset asks for all its exercises after its last '
        'round', () async {
      final cubit = await twoLifts(group: 'a');
      cubit
        ..toggleDone(first)
        ..toggleDone(benchFirst)
        ..toggleDone(second);
      expect(cubit.state.asking, isEmpty);
      cubit.toggleDone(benchSecond);
      expect(asked(cubit, 0), second);
      expect(asked(cubit, 1), benchSecond);
      // The bar asks one after the other.
      expect(cubit.state.questionRef, second);
      cubit.setEffort(second, const EffortStep.reserve(3));
      expect(cubit.state.questionRef, benchSecond);
      cubit.setEffort(benchSecond, const EffortStep.reserve(1));
      expect(cubit.state.questionRef, isNull);
      expect((setAt(cubit, second).rir, setAt(cubit, benchSecond).rir), (3, 1));
      await cubit.close();
    });

    group('in the bar', () {
      test('it outlasts the rest, run out or skipped', () async {
        final cubit = await twoLifts();
        cubit
          ..toggleDone(first)
          ..toggleDone(second);
        expect(cubit.state.rest?.after, second);
        expect(cubit.state.askingWithRest, isTrue);
        clock = clock.add(const Duration(seconds: 91));
        expect(cubit.state.questionRef, second);
        clock = now;
        cubit.skipRest();
        expect(cubit.state.rest, isNull);
        expect(cubit.state.questionRef, second);
        await cubit.close();
      });

      test('picking a set ends it and shows that set at once', () async {
        final cubit = await twoLifts();
        cubit
          ..toggleDone(first)
          ..toggleDone(second)
          ..selectSet(benchSecond);
        expect(cubit.state.questionRef, isNull);
        expect(cubit.state.entryWaitsForRest, isFalse);
        expect(cubit.state.selection, benchSecond);
        expect(cubit.state.rest, isNotNull);
        await cubit.close();
      });

      test('adding a set shows it at once', () async {
        final cubit = await twoLifts();
        cubit
          ..toggleDone(first)
          ..addSet(0, SetType.normal);
        expect(cubit.state.entryWaitsForRest, isFalse);
        expect(cubit.state.selection, (exercise: 0, set: 2));
        await cubit.close();
      });

      test('another tick ends it', () async {
        final cubit = await twoLifts();
        cubit
          ..toggleDone(first)
          ..toggleDone(second)
          ..toggleDone(benchFirst);
        expect(cubit.state.questionRef, isNull);
        await cubit.close();
      });

      test('the last set to do starts no rest and stays in the bar', () async {
        final cubit = await withSquat();
        cubit
          ..toggleDone(first)
          ..toggleDone(second);
        expect(cubit.state.rest, isNull);
        expect(cubit.state.selection, second);
        expect(cubit.state.questionRef, second);
        expect(cubit.state.askingWithRest, isFalse);
        expect(cubit.state.entryWaitsForRest, isFalse);
        await cubit.close();
      });

      test('opening the page again drops it without a rest', () async {
        final cubit = await twoLifts(rests: false);
        cubit
          ..toggleDone(first)
          ..toggleDone(second);
        expect(cubit.state.questionRef, second);
        cubit.pageOpened();
        expect(cubit.state.questionRef, isNull);
        expect(cubit.state.selection, benchFirst);
        await cubit.close();
      });

      test('opening the page again keeps it with a running rest', () async {
        final cubit = await twoLifts();
        cubit
          ..toggleDone(first)
          ..toggleDone(second)
          ..pageOpened();
        expect(cubit.state.questionRef, second);
        await cubit.close();
      });
    });

    test('a workout kept from before a relaunch asks nothing', () async {
      final cubit = await signedIn(
        local: LocalWorkouts(
          draft: workout('w1', [
            exercise('squat', [lift(100, 5)]),
            exercise('bench', [lift(60, 8, done: false)]),
          ]),
          rest: Rest(
            endsAt: now.add(const Duration(seconds: 60)),
            after: first,
          ),
        ),
      );
      expect(cubit.state.rest, isNotNull);
      expect(cubit.state.asking, isEmpty);
      expect(cubit.state.entryWaitsForRest, isFalse);
      await cubit.close();
    });

    test('opening the page again goes on where the user left it', () async {
      final cubit = await withSquat();
      cubit
        ..addExercises([bench], 'en')
        ..openExercise(1);
      expect(cubit.state.selection, (exercise: 1, set: 0));
      cubit.pageOpened();
      expect(cubit.state.selection, (exercise: 1, set: 0));
      await pumpEventQueue();
      expect(keptLocal().picked, (exercise: 1, set: 0));
      await cubit.close();
    });

    test('the pick is kept with the workout and comes back with it', () async {
      // The squat's second set is the next to do; the bench was open.
      final draft = workout('w0', [
        exercise('squat', [lift(100, 5), lift(100, 5, done: false)]),
        exercise('bench', [lift(60, 8, done: false)]),
      ]);
      const bench = (exercise: 1, set: 0);
      final cubit = await signedIn(
        local: LocalWorkouts(draft: draft, picked: bench),
      );
      cubit.pageOpened();
      expect(cubit.state.selection, bench);
      await cubit.close();
    });

    test('an answer while finishing is refused and keeps the '
        'question', () async {
      final cubit = await withSquat();
      cubit
        ..toggleDone(first)
        ..toggleDone(second);
      final finishing = cubit.finish();
      expect(cubit.state.status, WorkoutStatus.finishing);
      cubit.setEffort(second, const EffortStep.reserve(2));
      expect(asked(cubit, 0), second);
      expect(setAt(cubit, second).rir, isNull);
      await finishing;
      await cubit.close();
    });

    test('nothing is emitted once closed', () {
      fakeAsync((async) {
        late ActiveWorkoutCubit cubit;
        unawaited(withSquat(rests: false).then((built) => cubit = built));
        async.elapse(const Duration(seconds: 1));
        cubit.toggleDone(first);
        async.flushMicrotasks();
        final emitted = <ActiveWorkoutState>[];
        cubit.stream.listen(emitted.add);
        unawaited(cubit.close());
        async.flushMicrotasks();
        // Closing itself may still clear the stats.
        emitted.clear();
        async.elapse(const Duration(minutes: 1));
        expect(emitted, isEmpty);
      });
    });
  });

  group('editing', () {
    const first = (exercise: 0, set: 0);

    Future<ActiveWorkoutCubit> withSquat() async {
      final cubit = await signedIn();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    test('steppers move values from the suggestion while empty', () async {
      final cubit = await withSquat();
      // The program asks 100 kg × 5.
      cubit
        ..stepWeight(first, 1, WeightUnit.kg)
        ..stepReps(first, -1);
      var set = cubit.state.workout!.exercises.first.sets.first;
      expect((set.weightKg, set.reps), (102.5, 4));
      cubit
        ..stepWeight(first, -1, WeightUnit.lb)
        ..stepReps(first, 1);
      set = cubit.state.workout!.exercises.first.sets.first;
      expect(WeightUnit.lb.shownFromKg(set.weightKg!), 221);
      expect(set.reps, 5);
      await pumpEventQueue();
      expect(kept()!.exercises.first.sets.first, set);
      await cubit.close();
    });

    test('seconds step by 5, never below 1', () async {
      const plankSet = (exercise: 1, set: 0);
      final cubit = await withSquat();
      cubit
        ..addExercises([plank], 'en')
        ..stepDuration(plankSet, 1)
        ..stepDuration(plankSet, 1);
      expect(cubit.state.workout!.exercises[1].sets[0].durationS, 10);
      cubit
        ..setDuration(plankSet, '3')
        ..stepDuration(plankSet, -1);
      expect(cubit.state.workout!.exercises[1].sets[0].durationS, 1);
      await cubit.close();
    });

    test('a value typed in its box goes to its set in kilos', () async {
      final cubit = await withSquat();
      cubit
        ..typeWeight(first, 225, WeightUnit.lb)
        ..typeCount(first, 5);
      var set = cubit.state.workout!.exercises.first.sets.first;
      expect(set.weightKg, closeTo(102.06, 0.01));
      expect(set.reps, 5);
      cubit
        ..typeWeight(first, null, WeightUnit.lb)
        ..typeCount(first, null);
      set = cubit.state.workout!.exercises.first.sets.first;
      expect((set.weightKg, set.reps), (null, null));
      // A set that is gone meanwhile takes nothing.
      final before = cubit.state;
      cubit
        ..typeWeight((exercise: 0, set: 9), 80, WeightUnit.kg)
        ..typeCount((exercise: 9, set: 0), 8);
      expect(cubit.state, before);
      await cubit.close();
    });

    test('typing never unticks a done set', () async {
      final cubit = await withSquat();
      cubit
        ..setType(first, SetType.drop)
        ..addDrop(first)
        ..typeWeight(first, 100, WeightUnit.kg)
        ..typeCount(first, 5)
        ..typeWeight(first, 80, WeightUnit.kg, drop: 0)
        ..typeCount(first, 4, drop: 0)
        ..toggleDone(first);
      WorkoutSet set() => cubit.state.workout!.exercises.first.sets.first;
      final done = set();
      expect(done.done, isTrue);
      cubit
        ..typeWeight(first, null, WeightUnit.kg)
        ..typeWeight(first, 99999, WeightUnit.kg)
        ..typeCount(first, null)
        ..typeCount(first, 0)
        ..typeWeight(first, null, WeightUnit.kg, drop: 0)
        ..typeCount(first, 0, drop: 0);
      expect(set(), done);
      cubit
        ..typeCount(first, 6)
        ..typeCount(first, 3, drop: 0);
      expect(set().done, isTrue);
      expect((set().reps, set().drops.single.reps), (6, 3));
      await cubit.close();
    });

    test('a done set gets back the value from before the typing', () async {
      final cubit = await withSquat();
      cubit
        ..setType(first, SetType.drop)
        ..addDrop(first)
        ..typeWeight(first, 100, WeightUnit.kg)
        ..typeCount(first, 5)
        ..typeWeight(first, 80, WeightUnit.kg, drop: 0)
        ..typeCount(first, 4, drop: 0)
        ..toggleDone(first);
      WorkoutSet set() => cubit.state.workout!.exercises.first.sets.first;
      final done = set();
      cubit
        ..typingStarted(first)
        ..typeWeight(first, 8, WeightUnit.kg)
        ..typeWeight(first, null, WeightUnit.kg)
        ..typeCount(first, 12)
        ..typeCount(first, 12345)
        ..typeWeight(first, 7, WeightUnit.kg, drop: 0)
        ..typeWeight(first, 99999, WeightUnit.kg, drop: 0)
        ..typeCount(first, 6, drop: 0)
        ..typeCount(first, null, drop: 0);
      expect(set(), done);
      cubit.typeCount(first, 6);
      expect(set().reps, 6);
      await cubit.close();
    });

    test('a drop\'s steppers move its own values', () async {
      final cubit = await withSquat();
      cubit
        ..setType(first, SetType.drop)
        ..addDrop(first)
        ..typeWeight(first, 80, WeightUnit.kg, drop: 0)
        ..typeCount(first, 8, drop: 0)
        ..stepDropWeight(first, 0, -1, WeightUnit.kg)
        ..stepDropReps(first, 0, 1);
      expect(
        cubit.state.workout!.exercises.first.sets.first.drops.single,
        const Drop(weightKg: 77.5, reps: 9),
      );
      await cubit.close();
    });

    test('weights are typed in the unit and kept in kg', () async {
      final cubit = await withSquat();
      cubit.setWeight(first, '225', WeightUnit.lb);
      cubit.setReps(first, '5');
      final set = cubit.state.workout!.exercises.first.sets.first;
      expect(set.weightKg, closeTo(102.06, 0.01));
      expect(set.reps, 5);
      await pumpEventQueue();
      expect(kept()!.exercises.first.sets.first, set);
      await cubit.close();
    });

    test('ticking fills empty values from last time', () async {
      final cubit = await withSquat();
      stats['squat']!.add(applyWorkout(null, saved, 'squat'));
      await pumpEventQueue();
      expect(cubit.state.suggestion(first).weightKg, 100);
      cubit.toggleDone(first);
      expect(
        cubit.state.workout!.exercises.first.sets.first,
        const WorkoutSet(weightKg: 100, reps: 5, done: true),
      );
      cubit.toggleDone(first);
      expect(cubit.state.workout!.exercises.first.sets.first.done, isFalse);
      await cubit.close();
    });

    test('a set that cannot be completed is marked, not ticked', () async {
      final cubit = await signedIn();
      cubit
        ..startFree('Workout')
        ..addExercises([bench], 'en')
        ..toggleDone(first);
      expect(cubit.state.invalidSet, first);
      expect(cubit.state.workout!.exercises.first.sets.first.done, isFalse);
      cubit.setWeight(first, '60', WeightUnit.kg);
      expect(cubit.state.invalidSet, isNull);
      await cubit.close();
    });

    test('clearing a value of a done set unticks it', () async {
      final cubit = await withSquat();
      cubit.toggleDone(first);
      expect(cubit.state.workout!.exercises.first.sets.first.done, isTrue);
      cubit.setReps(first, '');
      expect(cubit.state.workout!.exercises.first.sets.first.done, isFalse);
      await cubit.close();
    });

    test('a first-time exercise carries the weight to its next set', () async {
      final cubit = await signedIn();
      cubit
        ..startFree('Workout')
        ..addExercises([bench], 'en')
        ..addSet(0, SetType.normal)
        ..setWeight(first, '60', WeightUnit.kg)
        ..setReps(first, '8')
        ..toggleDone(first);
      const second = (exercise: 0, set: 1);
      expect(cubit.state.suggestion(second).weightKg, 60);
      cubit.toggleDone(second);
      expect(
        cubit.state.workout!.exercises.first.sets[1],
        const WorkoutSet(weightKg: 60, reps: 8, done: true),
      );
      await cubit.close();
    });

    test('set types, drops, failure, effort and notes', () async {
      final cubit = await withSquat();
      cubit
        ..setType(first, SetType.drop)
        ..addDrop(first)
        ..setDropWeight(first, 0, '80', WeightUnit.kg)
        ..setDropReps(first, 0, '6')
        ..setEffort(first, EffortStep.failure)
        ..setSetNote(first, 'Grip slipped');
      expect(
        cubit.state.workout!.exercises.first.sets.first,
        const WorkoutSet(
          type: SetType.drop,
          toFailure: true,
          rir: 0,
          note: 'Grip slipped',
          drops: [Drop(weightKg: 80, reps: 6)],
        ),
      );
      cubit.setType(first, SetType.warmup);
      expect(cubit.state.workout!.exercises.first.sets.first.drops, isEmpty);
      await cubit.close();
    });

    test('duration exercises have no drop sets', () async {
      final cubit = await signedIn();
      cubit
        ..startFree('Workout')
        ..addExercises([plank], 'en')
        ..setType(first, SetType.drop);
      expect(
        cubit.state.workout!.exercises.first.sets.first.type,
        SetType.normal,
      );
      await cubit.close();
    });

    test('sets are added and removed', () async {
      final cubit = await withSquat();
      cubit.addSet(0, SetType.normal);
      expect(cubit.state.workout!.exercises.first.sets, hasLength(3));
      cubit.removeSet((exercise: 0, set: 1));
      expect(cubit.state.workout!.exercises.first.sets, hasLength(2));
      await cubit.close();
    });

    test('exercises are added, swapped, grouped, moved and removed', () async {
      final cubit = await withSquat();
      cubit.addExercises([bench, plank], 'en');
      List<String> ids() => [
        for (final e in cubit.state.workout!.exercises) e.exerciseId,
      ];
      expect(ids(), ['squat', 'bench', 'plank']);
      cubit.swapExercise(1, plank, 'en');
      expect(
        cubit.state.workout!.exercises[1].loggingType,
        LoggingType.duration,
      );
      cubit.swapExercise(1, bench, 'en');
      cubit.linkWithNext(0);
      expect(cubit.state.workout!.exercises.map((e) => e.group), [
        'A',
        'A',
        null,
      ]);
      cubit.moveExercise(2, 0);
      expect(ids(), ['plank', 'squat', 'bench']);
      cubit.removeExercise(1);
      expect(ids(), ['plank', 'bench']);
      expect(cubit.state.workout!.exercises.last.group, isNull);
      await cubit.close();
    });

    test('notes are kept, blank ones removed', () async {
      final cubit = await withSquat();
      cubit
        ..setNote('Good day')
        ..setExerciseNote(0, 'Belt');
      expect(cubit.state.workout!.note, 'Good day');
      expect(cubit.state.workout!.exercises.first.note, 'Belt');
      cubit.setExerciseNote(0, '  ');
      expect(cubit.state.workout!.exercises.first.note, isNull);
      await cubit.close();
    });

    test('follows the stats of exactly the workout\'s exercises', () async {
      final cubit = await withSquat();
      expect(stats.keys, ['squat']);
      expect(stats['squat']!.hasListener, isTrue);
      cubit.swapExercise(0, bench, 'en');
      await pumpEventQueue();
      expect(stats['squat']!.hasListener, isFalse);
      expect(stats['bench']!.hasListener, isTrue);
      await cubit.close();
    });
  });

  group('selection', () {
    Future<ActiveWorkoutCubit> withSquat() async {
      final cubit = await signedIn();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    test('starts on the next set to do, a tick moves it on', () async {
      final cubit = await withSquat();
      cubit.addExercises([bench], 'en');
      expect(cubit.state.selection, (exercise: 0, set: 0));
      cubit.toggleDone((exercise: 0, set: 0));
      expect(cubit.state.selection, (exercise: 0, set: 1));
      // The exercise's last set opens the next one.
      cubit.toggleDone((exercise: 0, set: 1));
      expect(cubit.state.selection, (exercise: 1, set: 0));
      // Unticking keeps the set selected.
      cubit
        ..selectSet((exercise: 0, set: 1))
        ..toggleDone((exercise: 0, set: 1));
      expect(cubit.state.selection, (exercise: 0, set: 1));
      await cubit.close();
    });

    test('a set that cannot be ticked stays selected', () async {
      final cubit = await signedIn();
      cubit
        ..startFree('Workout')
        ..addExercises([bench], 'en')
        ..toggleDone((exercise: 0, set: 0));
      expect(cubit.state.invalidSet, (exercise: 0, set: 0));
      expect(cubit.state.selection, (exercise: 0, set: 0));
      await cubit.close();
    });

    test('a superset moves round by round', () async {
      final cubit = await withSquat();
      cubit
        ..addExercises([bench], 'en')
        ..linkWithNext(0)
        ..setWeight((exercise: 1, set: 0), '60', WeightUnit.kg)
        ..setReps((exercise: 1, set: 0), '8')
        ..addSet(1, SetType.normal)
        ..toggleDone((exercise: 0, set: 0));
      expect(cubit.state.selection, (exercise: 1, set: 0));
      cubit.toggleDone((exercise: 1, set: 0));
      expect(cubit.state.selection, (exercise: 0, set: 1));
      await cubit.close();
    });

    test(
      'an added set is selected; a warm-up goes before working sets',
      () async {
        final cubit = await withSquat();
        cubit.addSet(0, SetType.drop);
        expect(cubit.state.workout!.exercises[0].sets[2].type, SetType.drop);
        expect(cubit.state.selection, (exercise: 0, set: 2));
        cubit.addSet(0, SetType.warmup);
        expect(cubit.state.workout!.exercises[0].sets.map((s) => s.type), [
          SetType.warmup,
          SetType.normal,
          SetType.normal,
          SetType.drop,
        ]);
        expect(cubit.state.selection, (exercise: 0, set: 0));
        cubit.addSet(0, SetType.warmup);
        expect(cubit.state.workout!.exercises[0].sets[1].type, SetType.warmup);
        expect(cubit.state.selection, (exercise: 0, set: 1));
        await cubit.close();
      },
    );

    test('duration exercises get a normal set for a drop set', () async {
      final cubit = await signedIn();
      cubit
        ..startFree('Workout')
        ..addExercises([plank], 'en')
        ..addSet(0, SetType.drop);
      expect(cubit.state.workout!.exercises[0].sets.map((s) => s.type), [
        SetType.normal,
        SetType.normal,
      ]);
      await cubit.close();
    });

    test('removing sets and exercises, and moving, keep it in place', () async {
      final cubit = await withSquat();
      cubit
        ..addExercises([bench, plank], 'en')
        ..openExercise(2);
      expect(cubit.state.selection, (exercise: 2, set: 0));
      cubit.moveExercise(2, 0);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      cubit.removeExercise(1);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      cubit
        ..addSet(1, SetType.normal)
        ..selectSet((exercise: 1, set: 1))
        ..removeSet((exercise: 1, set: 0));
      expect(cubit.state.selection, (exercise: 1, set: 0));
      // Its own exercise removed: the next set to do.
      cubit.removeExercise(1);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      await cubit.close();
    });

    test('a set made a warm-up moves before the working sets', () async {
      final cubit = await withSquat();
      List<SetType> types() => [
        for (final s in cubit.state.workout!.exercises[0].sets) s.type,
      ];
      cubit
        ..addSet(0, SetType.drop)
        ..selectSet((exercise: 0, set: 2))
        ..addDrop((exercise: 0, set: 2))
        ..setType((exercise: 0, set: 2), SetType.warmup);
      expect(types(), [SetType.warmup, SetType.normal, SetType.normal]);
      expect(cubit.state.workout!.exercises[0].sets[0].drops, isEmpty);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      // Another set picked: it moves along as the warm-up passes it.
      cubit
        ..selectSet((exercise: 0, set: 1))
        ..setType((exercise: 0, set: 2), SetType.warmup);
      expect(types(), [SetType.warmup, SetType.warmup, SetType.normal]);
      expect(cubit.state.selection, (exercise: 0, set: 2));
      // A warm-up made a working set becomes the first of them.
      cubit.setType((exercise: 0, set: 0), SetType.normal);
      expect(types(), [SetType.warmup, SetType.normal, SetType.normal]);
      expect(cubit.state.selection, (exercise: 0, set: 2));
      // Normal and drop sets stay in place.
      cubit.setType((exercise: 0, set: 1), SetType.drop);
      expect(types(), [SetType.warmup, SetType.drop, SetType.normal]);
      await cubit.close();
    });

    test('a card moves whole and the selection follows it', () async {
      final cubit = await withSquat();
      cubit
        ..addExercises([bench, plank], 'en')
        ..linkWithNext(0)
        ..selectSet((exercise: 1, set: 0));
      List<String> ids() => [
        for (final e in cubit.state.workout!.exercises) e.exerciseId,
      ];
      // Blocks: [squat, bench] as a superset, then plank.
      cubit.moveBlock(0, 1);
      expect(ids(), ['plank', 'squat', 'bench']);
      expect(cubit.state.workout!.exercises.map((e) => e.group), [
        null,
        'A',
        'A',
      ]);
      expect(cubit.state.selection, (exercise: 2, set: 0));
      cubit.moveBlock(1, 0);
      expect(ids(), ['squat', 'bench', 'plank']);
      expect(cubit.state.selection, (exercise: 1, set: 0));
      cubit.moveBlock(0, 2);
      expect(ids(), ['squat', 'bench', 'plank']);
      await cubit.close();
    });

    test('opening an exercise selects its first set to do', () async {
      final cubit = await withSquat();
      cubit
        ..addExercises([bench], 'en')
        ..openExercise(1);
      expect(cubit.state.selection, (exercise: 1, set: 0));
      cubit.openExercise(0);
      expect(cubit.state.selection, (exercise: 0, set: 0));
      await cubit.close();
    });

    test('skipping the rest keeps the selection', () async {
      final cubit = await withSquat();
      cubit.toggleDone((exercise: 0, set: 0));
      final selected = cubit.state.selection;
      cubit.skipRest();
      expect(cubit.state.selection, selected);
      await cubit.close();
    });

    test('effort is stored as reps in reserve, failure as before', () async {
      final cubit = await withSquat();
      const first = (exercise: 0, set: 0);
      cubit.setEffort(first, const EffortStep.reserve(2));
      expect(cubit.state.workout!.exercises[0].sets[0].rir, 2);
      cubit.setEffort(first, EffortStep.failure);
      final set = cubit.state.workout!.exercises[0].sets[0];
      expect((set.rir, set.toFailure), (0, true));
      cubit.setEffort(first, null);
      final cleared = cubit.state.workout!.exercises[0].sets[0];
      expect((cleared.rir, cleared.toFailure), (null, false));
      await cubit.close();
    });

    test('the next workout starts with nothing picked', () async {
      final cubit = await withSquat();
      cubit.selectSet((exercise: 0, set: 1));
      await cubit.discard();
      expect(cubit.state.picked, isNull);
      await cubit.close();
    });
  });

  group('finish', () {
    final draft = Workout(
      id: 'w1',
      startedAt: now,
      programId: 'p1',
      dayIndex: 0,
      name: 'Legs',
      exercises: [
        exercise('squat', [lift(100, 5), const WorkoutSet()]),
      ],
    );

    test(
      'stores it with the program advance and keeps it until confirmed',
      () async {
        final confirmed = Completer<Result<bool>>();
        when(() => repository.isStored('u1', 'w1'))
            .thenAnswer((_) => confirmed.future);
        final cubit = await signedIn(draft: draft);
        clock = end;
        await cubit.finish();

        expect(cubit.state.status, WorkoutStatus.finished);
        final finished = cubit.state.workout!;
        expect(finished.finishedAt, end);
        expect(finished.exercises.single.sets, [lift(100, 5)]);
        expect(cubit.state.summary!.setCount, 1);
        final advance =
            verify(
                  () => repository.saveWorkout(
                    'u1',
                    finished,
                    any(),
                    advance: captureAny(named: 'advance'),
                  ),
                ).captured.single
                as ActiveProgram;
        expect(advance.nextDayIndex, 1);
        expect(advance.nextDate, CalendarDate(2026, 11, 16));
        await pumpEventQueue();
        // Read offline (no stats at all): squat's stats are rebuilt later.
        expect(
          keptLocal(),
          LocalWorkouts(finished: [finished], staleStats: const {'squat'}),
        );

        confirmed.complete(const Ok(true));
        await pumpEventQueue();
        expect(keptLocal(), const LocalWorkouts());
        verify(() => repository.workoutsWith('u1', 'squat')).called(1);
        verify(() => repository.saveStats('u1', 'squat', null)).called(1);

        cubit.summaryShown();
        expect(cubit.state.status, WorkoutStatus.none);
        expect(cubit.state.workout, isNull);
        await cubit.close();
      },
    );

    test('a finish is logged with the count of workouts', () async {
      final cubit = await signedIn(draft: draft);
      clock = end;
      await cubit.finish();
      await pumpEventQueue();

      expect(telemetry.logged.first, [
        'workout_complete',
        {
          'source': 'program',
          'duration_min': end.difference(now).inMinutes,
          'exercises': 1,
          'sets': 1,
          'records': 0,
          'self_ended': 'false',
          'workout_count': 5,
        },
      ]);
      expect(telemetry.names, isNot(contains('first_workout_complete')));
      await cubit.close();
    });

    test('a count the server did not give is left out, the first workout '
        'still told by the summary', () async {
      when(() => repository.hasWorkouts(any()))
          .thenAnswer((_) async => const Ok(false));
      when(() => repository.countWorkouts(any(), before: any(named: 'before')))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      await pumpEventQueue();

      expect(telemetry.names, ['workout_complete', 'first_workout_complete']);
      expect(telemetry.events.first.$2, isNot(contains('workout_count')));
      // The summary's paywall moment still counts it as the first.
      expect(cubit.state.workoutCount, 1);
      await cubit.close();
    });

    test('the first workout ever is logged as such', () async {
      when(() => repository.hasWorkouts(any()))
          .thenAnswer((_) async => const Ok(false));
      when(() => repository.countWorkouts(any(), before: any(named: 'before')))
          .thenAnswer((_) async => const Ok(0));
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      await pumpEventQueue();

      expect(telemetry.names, ['workout_complete', 'first_workout_complete']);
      expect(telemetry.events.first.$2['workout_count'], 1);
      expect(cubit.state.workoutCount, 1);
      await cubit.close();
    });

    test('the summary knows how many workouts the user finished', () async {
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      expect(cubit.state.workoutCount, 5);
      await cubit.close();
    });

    test(
      'programs not yet loaded leave the program, said in the summary',
      () async {
        when(() => programs.state).thenReturn(const ProgramListState());
        final cubit = await signedIn(draft: draft);
        await cubit.finish();
        expect(cubit.state.summary!.programUnknown, isTrue);
        verify(() => repository.saveWorkout('u1', any(), any(), advance: null))
            .called(1);
        await cubit.close();
      },
    );

    test('a refused workout comes back in progress', () async {
      when(() => repository.isStored('u1', 'w1'))
          .thenAnswer((_) async => const Ok(false));
      final cubit = await signedIn(draft: draft);
      clock = end;
      await cubit.finish();
      // Its summary is open; it comes back once that is put away.
      expect(cubit.state.status, WorkoutStatus.finished);
      cubit.summaryShown();
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.restored, 'Legs');
      final back = cubit.state.workout!;
      expect(back.id, 'w1');
      expect(back.finishedAt, isNull);
      expect(back.exercises.single.sets, [lift(100, 5)]);
      // An older version reads its end as the last set's time.
      expect(
        keptLocal(),
        LocalWorkouts(draft: back, lastSetAt: end, refused: const {'w1'}),
      );
      cubit.restoredShown();
      expect(cubit.state.restored, isNull);
      await cubit.close();
    });

    group('a refused workout left open', () {
      final refused = workout(
        'w0',
        [
          exercise('squat', [lift(100, 5), lift(100, 5, done: false)]),
        ],
        startedAt: now,
        finishedAt: end,
      );

      setUp(
        () =>
            when(() => repository.isStored('u1', 'w0'))
                .thenAnswer((_) async => const Ok(false)),
      );

      test('never ends or vanishes by itself, and keeps its end', () async {
        clock = now.add(const Duration(hours: 1));
        final cubit = await signedIn(local: LocalWorkouts(finished: [refused]));
        clock = now.add(const Duration(hours: 20));
        cubit.appShown();
        await pumpEventQueue();
        expect(cubit.state.status, WorkoutStatus.active);
        expect(cubit.state.workout!.id, 'w0');
        verifyNever(
          () => endNotice.schedule(
            any(),
            title: any(named: 'title'),
            body: any(named: 'body'),
          ),
        );

        await cubit.finish();
        expect(cubit.state.status, WorkoutStatus.finished);
        expect(cubit.state.workout!.finishedAt, end);
        expect(cubit.state.selfEnded, isFalse);
        await cubit.close();
      });

      test('stays through a relaunch and an edit, and keeps its end', () async {
        final first = await signedIn(local: LocalWorkouts(finished: [refused]));
        final onDevice = keptLocal();
        await first.close();

        clock = now.add(const Duration(days: 2));
        final cubit = await signedIn(local: onDevice);
        cubit.setNote('back');
        await pumpEventQueue();
        expect(cubit.state.status, WorkoutStatus.active);
        await cubit.finish();
        expect(cubit.state.workout!.finishedAt, end);
        await cubit.close();
      });

      test('ends at a set ticked later, still not by itself', () async {
        final cubit = await signedIn(local: LocalWorkouts(finished: [refused]));
        final ticked = clock = now.add(const Duration(hours: 3));
        cubit.toggleDone((exercise: 0, set: 1));
        clock = now.add(const Duration(hours: 20));
        cubit.appShown();
        await pumpEventQueue();
        expect(cubit.state.status, WorkoutStatus.active);

        await cubit.finish();
        expect(cubit.state.workout!.finishedAt, ticked);
        expect(cubit.state.workout!.doneSetCount, 2);
        await cubit.close();
      });

      test('keeps its end when a set is corrected days later', () async {
        final cubit = await signedIn(local: LocalWorkouts(finished: [refused]));
        expect(cubit.state.keptEnd, end);
        clock = end.add(workoutIdleLimit);
        const set = (exercise: 0, set: 0);
        cubit
          ..setWeight(set, '', WeightUnit.kg)
          ..setWeight(set, '95', WeightUnit.kg)
          ..toggleDone(set);
        expect(cubit.state.workout!.exercises.first.sets.first, lift(95, 5));
        expect(cubit.state.keptEnd, end);
        await cubit.finish();
        expect(cubit.state.workout!.finishedAt, end);
        expect(cubit.state.keptEnd, isNull);
        await cubit.close();
      });

      test('keeps its end when its undone set becomes a warm-up', () async {
        final cubit = await signedIn(local: LocalWorkouts(finished: [refused]));
        clock = now.add(const Duration(hours: 3));
        cubit.setType((exercise: 0, set: 1), SetType.warmup);
        expect(cubit.state.workout!.exercises.first.sets.last, lift(100, 5));
        expect(cubit.state.keptEnd, end);
        await cubit.close();
      });

      test('stays when an older version brought it back, ending at most the '
          'idle limit after its start', () async {
        final draft = workout('w0', refused.exercises, startedAt: now);
        final latest = now.add(workoutIdleLimit);
        clock = now.add(const Duration(hours: 20));
        final cubit = await signedIn(
          local: LocalWorkouts(draft: draft, refused: const {'w0'}),
        );
        expect(keptLocal().lastSetAt, latest);
        clock = clock.add(const Duration(hours: 20));
        cubit.appShown();
        await pumpEventQueue();
        expect(cubit.state.status, WorkoutStatus.active);
        expect(cubit.state.workout, draft);
        expect(cubit.state.keptEnd, latest);
        expect(cubit.state.elapsedAt(clock), workoutIdleLimit);
        await cubit.close();
      });
    });

    test('a refused workout finished again is logged once', () async {
      final answers = [const Ok<bool>(false), const Ok<bool>(true)];
      when(() => repository.isStored('u1', 'w1'))
          .thenAnswer((_) async => answers.removeAt(0));
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      cubit.summaryShown();
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.active);

      await cubit.finish();
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.finished);
      expect(
        telemetry.names.where((name) => name == 'workout_complete'),
        hasLength(1),
      );
      expect(keptLocal().refused, isEmpty);
      await cubit.close();
    });

    test('a refused workout discarded is no longer kept as one', () async {
      when(() => repository.isStored('u1', 'w1'))
          .thenAnswer((_) async => const Ok(false));
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      cubit.summaryShown();
      await pumpEventQueue();
      expect(keptLocal().refused, {'w1'});

      await cubit.discard();
      expect(keptLocal().refused, isEmpty);
      await cubit.close();
    });

    test('a refused workout kept from before is not logged when finished '
        'again', () async {
      final refused = workout('w0', [
        exercise('squat', [lift(100, 5)]),
      ]);
      final cubit = await signedIn(
        local: LocalWorkouts(draft: refused, refused: const {'w0'}),
      );
      await cubit.finish();
      await pumpEventQueue();

      expect(cubit.state.status, WorkoutStatus.finished);
      expect(telemetry.names, isNot(contains('workout_complete')));
      await cubit.close();
    });

    test('a refused workout kept from before comes back on launch', () async {
      final refused = workout('w0', [
        exercise('squat', [lift(100, 5)]),
      ], finishedAt: end);
      when(() => repository.isStored('u1', 'w0'))
          .thenAnswer((_) async => const Ok(false));
      final cubit = await signedIn(local: LocalWorkouts(finished: [refused]));
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.workout!.id, 'w0');
      expect(cubit.state.restored, refused.name);
      await cubit.close();
    });

    test('while one is in progress a refused one waits its turn', () async {
      final refused = workout('w0', [
        exercise('squat', [lift(100, 5)]),
      ], finishedAt: end);
      when(() => repository.isStored('u1', 'w0'))
          .thenAnswer((_) async => const Ok(false));
      final cubit = await signedIn(
        local: LocalWorkouts(draft: draft, finished: [refused]),
      );
      expect(cubit.state.workout, draft);
      await cubit.discard();
      await pumpEventQueue();
      expect(cubit.state.workout!.id, 'w0');
      await cubit.close();
    });

    test('stale stats wait while the server cannot be asked', () {
      final answers = [const Err<bool>(NetworkFailure()), const Ok<bool>(true)];
      when(() => repository.isStored('u1', 'w0'))
          .thenAnswer((_) async => answers.removeAt(0));
      when(() => store.load('u1')).thenAnswer(
        (_) async => Ok(
          LocalWorkouts(
            finished: [workout('w0', const [], finishedAt: end)],
            staleStats: const {'bench'},
          ),
        ),
      );
      onFakeTime(build, (async, _) {
        users.add(alice);
        async.flushMicrotasks();
        async.elapse(retryDelay - const Duration(microseconds: 1));
        verifyNever(() => repository.workoutsWith(any(), any()));
        async.elapse(const Duration(microseconds: 1));
        verify(() => repository.workoutsWith('u1', 'bench')).called(1);
        expect(keptLocal(), const LocalWorkouts());
      });
    });

    test('a failure keeps the workout in progress', () async {
      when(() => repository.getStats(any(), any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      final cubit = await signedIn(draft: draft);
      await cubit.finish();
      expect(cubit.state.status, WorkoutStatus.active);
      expect(cubit.state.workout, draft);
      expect(cubit.state.failure, isA<NetworkFailure>());
      cubit.failureShown();
      expect(cubit.state.failure, isNull);
      await cubit.close();
    });

    test('a free workout is saved as a program', () async {
      when(() => programRepository.createProgram('u1', any()))
          .thenAnswer((_) async => const Ok('p9'));
      final cubit = await signedIn(draft: saved);
      await cubit.finish();
      await cubit.saveAsProgram('Mine');
      expect(cubit.state.savedProgramId, 'p9');
      final program =
          verify(() => programRepository.createProgram('u1', captureAny()))
                  .captured
                  .single
              as Program;
      expect(program.name, 'Mine');
      // Once is enough.
      await cubit.saveAsProgram('Again');
      verifyNever(() => programRepository.createProgram('u1', any()));
      await cubit.close();
    });
  });

  group('stats that fail', () {
    late List<StreamController<ExerciseStats?>> streams;

    setUp(() {
      streams = [];
      when(() => store.load('u1'))
          .thenAnswer((_) async => Ok(LocalWorkouts(draft: saved)));
      when(() => repository.watchStats('u1', 'squat')).thenAnswer((_) {
        streams.add(StreamController());
        return streams.last.stream;
      });
    });

    test('are followed again after a while', () {
      onFakeTime(build, (async, cubit) {
        users.add(alice);
        async.flushMicrotasks();
        streams.single.addError(const NetworkFailure());
        async.flushMicrotasks();
        // An edit meanwhile does not hurry it.
        cubit.setNote('x');
        async.elapse(retryDelay - const Duration(microseconds: 1));
        expect(streams, hasLength(1));

        async.elapse(const Duration(microseconds: 1));
        streams.last.add(const ExerciseStats());
        async.flushMicrotasks();
        expect(streams, hasLength(2));
        expect(cubit.state.stats, {'squat': const ExerciseStats()});
      });
    });

    // In real time: closing waits for subscriptions made outside fake time.
    test('are not followed again once the cubit closed', () async {
      final cubit = await signedIn(draft: saved);
      streams.single.addError(const NetworkFailure());
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      await Future<void>.delayed(retryDelay * 3);
      expect(streams, hasLength(1));
    });

    test('followed again during a finish leave the others followed', () {
      when(() => store.load('u1')).thenAnswer(
        (_) async => Ok(
          LocalWorkouts(
            draft: workout('w1', [
              exercise('squat', [lift(100, 5)]),
              exercise('bench', [lift(60, 5)]),
            ]),
          ),
        ),
      );
      onFakeTime(build, (async, cubit) {
        final read = Completer<Result<Map<String, StatsRead>>>();
        when(() => repository.getStats('u1', any()))
            .thenAnswer((_) => read.future);
        users.add(alice);
        async.flushMicrotasks();
        streams.single.addError(const NetworkFailure());
        async.flushMicrotasks();
        unawaited(cubit.finish());
        async.elapse(retryDelay);
        read.complete(const Err(NetworkFailure()));
        async.flushMicrotasks();
        expect(cubit.state.status, WorkoutStatus.active);
        expect(streams, hasLength(2));
        expect(streams.last.hasListener, isTrue);
        expect(stats['bench']!.hasListener, isTrue);
      });
    });

    test('are given up after some tries', () {
      onFakeTime(build, (async, cubit) {
        users.add(alice);
        async.flushMicrotasks();
        for (var i = 0; i < ActiveWorkoutCubit.maxStatsRetries + 3; i++) {
          if (!streams.last.isClosed) {
            streams.last.addError(const NetworkFailure());
            unawaited(streams.last.close());
          }
          async.elapse(retryDelay);
        }
        expect(streams, hasLength(1 + ActiveWorkoutCubit.maxStatsRetries));
      });
    });
  });

  test('discarding drops the kept draft', () async {
    final cubit = await signedIn(draft: saved);
    await cubit.discard();
    await pumpEventQueue();
    expect(cubit.state.status, WorkoutStatus.none);
    expect(cubit.state.workout, isNull);
    expect(keptLocal(), const LocalWorkouts());
    await cubit.close();
  });

  group('rest', () {
    const first = (exercise: 0, set: 0);
    const second = (exercise: 0, set: 1);
    final restEnd = now.add(const Duration(seconds: 90));

    /// Squat, two sets, a program rest of 90 s.
    Future<ActiveWorkoutCubit> withSquat() async {
      final cubit = await signedIn();
      settings.add(userSettings);
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    test('a tick starts the rest and keeps it with the workout', () async {
      final cubit = await withSquat();
      cubit.toggleDone(first);
      expect(cubit.state.rest, Rest(endsAt: restEnd, after: first));
      await pumpEventQueue();
      expect(keptLocal().rest, cubit.state.rest);
      await cubit.close();
    });

    test('a free workout rests the exercise\'s default', () async {
      final cubit = await signedIn();
      cubit
        ..startWith(squat, 'Workout', 'en')
        ..addSet(0, SetType.normal)
        ..setWeight(first, '100', WeightUnit.kg)
        ..setReps(first, '5')
        ..toggleDone(first);
      expect(cubit.state.rest!.endsAt, now.add(const Duration(seconds: 90)));
      await cubit.close();
    });

    test('without a program or exercise rest, the user\'s default', () async {
      final mine = Exercise.custom(
        id: '${Exercise.customIdPrefix}1',
        name: 'My Row',
        loggingType: LoggingType.reps,
        mainMuscles: const [Muscle.lat],
      );
      final cubit = await signedIn();
      settings.add(userSettings);
      await pumpEventQueue();
      cubit
        ..startWith(mine, 'Workout', 'en')
        ..addSet(0, SetType.normal)
        ..setReps(first, '10')
        ..toggleDone(first);
      expect(cubit.state.rest!.endsAt, now.add(const Duration(seconds: 75)));
      await cubit.close();
    });

    test('another user\'s settings are never used', () async {
      final mine = Exercise.custom(
        id: '${Exercise.customIdPrefix}1',
        name: 'My Row',
        loggingType: LoggingType.reps,
        mainMuscles: const [Muscle.lat],
      );
      final cubit = await signedIn();
      settings.add(userSettings);
      await pumpEventQueue();
      users.add(bob);
      await pumpEventQueue();
      cubit
        ..startWith(mine, 'Workout', 'en')
        ..addSet(0, SetType.normal)
        ..setReps(first, '10')
        ..toggleDone(first);
      // Bob's settings have not arrived: the defaults, not Alice's 75 s.
      expect(cubit.state.rest!.endsAt, now.add(const Duration(seconds: 90)));
      await cubit.close();
    });

    test('nothing starts while the timer is off', () async {
      final cubit = await withSquat();
      settings.add(
        userSettings.copyWith(
          restTimer: const RestTimerSettings(enabled: false),
        ),
      );
      await pumpEventQueue();
      cubit.toggleDone(first);
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });

    test('nothing starts once the timer is turned off before the settings are '
        'loaded, nor is effort asked', () async {
      final cubit = await signedIn(settingsArrive: false);
      await settingsCubit.update(
        (s) => s.copyWith(
          askEffort: false,
          restTimer: s.restTimer.copyWith(enabled: false),
        ),
      );
      cubit
        ..startFree('Workout')
        ..addExercises([squat], 'en')
        ..setReps(first, '10')
        ..toggleDone(first);
      expect(cubit.state.rest, isNull);
      expect(cubit.state.questionRef, isNull);
      await cubit.close();
    });

    test('unticking the set ends its rest, another set\'s does not', () async {
      final cubit = await withSquat();
      cubit
        ..addSet(0, SetType.normal)
        ..toggleDone(first)
        ..toggleDone(second);
      expect(cubit.state.rest!.after, second);
      cubit.toggleDone(first);
      expect(cubit.state.rest!.after, second);
      cubit.toggleDone(second);
      expect(cubit.state.rest, isNull);
      await pumpEventQueue();
      expect(keptLocal().rest, isNull);
      await cubit.close();
    });

    test('an edit that unticks the set ends its rest too', () async {
      final cubit = await withSquat();
      cubit
        ..toggleDone(first)
        ..setReps(first, '');
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });

    test('a new tick starts the rest again', () async {
      final cubit = await withSquat();
      cubit
        ..addSet(0, SetType.normal)
        ..toggleDone(first);
      clock = now.add(const Duration(seconds: 30));
      cubit.toggleDone(second);
      expect(
        cubit.state.rest,
        Rest(endsAt: clock.add(const Duration(seconds: 90)), after: second),
      );
      await cubit.close();
    });

    test('a type change that moves the ticked set forgets it', () async {
      final cubit = await withSquat();
      cubit
        ..toggleDone(second)
        ..setType(second, SetType.warmup);
      // The ticked set is now the first; the rest runs on without it.
      expect(cubit.state.workout!.exercises[0].sets[0].done, isTrue);
      expect(cubit.state.rest, Rest(endsAt: restEnd));
      await cubit.close();
    });

    test('a warm-up leaves the running rest alone', () async {
      final cubit = await withSquat();
      // The first set made a warm-up stays where it is; a third is left.
      cubit
        ..addSet(0, SetType.normal)
        ..setType(first, SetType.warmup)
        ..toggleDone(second)
        ..toggleDone(first);
      expect(cubit.state.rest, Rest(endsAt: restEnd, after: second));
      await cubit.close();
    });

    test('+15 s and skip', () async {
      final cubit = await withSquat();
      cubit
        ..toggleDone(first)
        ..extendRest();
      expect(cubit.state.rest!.endsAt, restEnd.add(restExtension));
      await pumpEventQueue();
      expect(keptLocal().rest!.endsAt, restEnd.add(restExtension));
      cubit.skipRest();
      expect(cubit.state.rest, isNull);
      await pumpEventQueue();
      expect(keptLocal().rest, isNull);
      await cubit.close();
    });

    test('-15 s moves the end, kept, and ends a rest with less left', () async {
      final cubit = await withSquat();
      cubit
        ..toggleDone(first)
        ..shortenRest();
      final shortened = restEnd.subtract(restExtension);
      expect(cubit.state.rest!.endsAt, shortened);
      await pumpEventQueue();
      expect(keptLocal().rest!.endsAt, shortened);
      clock = shortened.subtract(const Duration(seconds: 10));
      cubit.shortenRest();
      expect(cubit.state.rest, isNull);
      await pumpEventQueue();
      expect(keptLocal().rest, isNull);
      await cubit.close();
    });

    test('+15 s does nothing once the rest is over', () async {
      final cubit = await withSquat();
      cubit.toggleDone(first);
      clock = restEnd;
      cubit.extendRest();
      expect(cubit.state.rest!.endsAt, restEnd);
      await cubit.close();
    });

    test('moving sets keeps the rest but forgets its set', () async {
      final cubit = await signedIn();
      cubit
        ..startWith(squat, 'Workout', 'en')
        ..addExercises([bench], 'en')
        ..setWeight(first, '100', WeightUnit.kg)
        ..setReps(first, '5')
        ..toggleDone(first)
        ..moveExercise(0, 1);
      expect(cubit.state.rest, Rest(endsAt: restEnd));
      // The squat set, now the second exercise's, no longer ends it.
      cubit.toggleDone((exercise: 1, set: 0));
      expect(cubit.state.rest, Rest(endsAt: restEnd));
      await cubit.close();
    });

    test('removing the last exercise ends the rest', () async {
      final cubit = await signedIn();
      cubit
        ..startWith(squat, 'Workout', 'en')
        ..addSet(0, SetType.normal)
        ..setWeight(first, '100', WeightUnit.kg)
        ..setReps(first, '5')
        ..toggleDone(first);
      expect(cubit.state.rest, isNotNull);
      cubit.removeExercise(0);
      expect(cubit.state.inProgress, isFalse);
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });

    test('discarding ends the rest', () async {
      final cubit = await withSquat();
      cubit.toggleDone(first);
      await cubit.discard();
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });

    test('finishing ends the rest', () async {
      final cubit = await withSquat();
      cubit.toggleDone(first);
      await cubit.finish();
      expect(cubit.state.status, WorkoutStatus.finished);
      expect(cubit.state.rest, isNull);
      expect(keptLocal().rest, isNull);
      await cubit.close();
    });

    test('a kept rest comes back with its workout', () async {
      final rest = Rest(endsAt: restEnd, after: first);
      final cubit = await signedIn(
        local: LocalWorkouts(draft: saved, rest: rest),
      );
      expect(cubit.state.rest, rest);
      await cubit.close();
    });

    test('another user never gets the previous one\'s rest', () async {
      final cubit = await signedIn(
        local: LocalWorkouts(
          draft: saved,
          rest: Rest(endsAt: restEnd),
        ),
      );
      users.add(bob);
      await pumpEventQueue();
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });
  });

  group('stored workout changes', () {
    test('stats from the cache are rebuilt from the server', () async {
      final cubit = await signedIn();
      cubit.storedWorkoutChanged(
        'u1',
        'w0',
        deleted: false,
        staleStats: const {'squat'},
      );
      await pumpEventQueue();
      verify(() => repository.workoutsWith('u1', 'squat')).called(1);
      verify(() => repository.saveStats('u1', 'squat', null)).called(1);
      expect(keptLocal(), const LocalWorkouts());
      await cubit.close();
    });

    test('a deleted workout awaiting confirmation never comes back', () async {
      final finished = workout('w0', [
        exercise('squat', [lift(100, 5)]),
      ], finishedAt: end);
      final stored = Completer<Result<bool>>();
      when(() => repository.isStored('u1', 'w0'))
          .thenAnswer((_) => stored.future);
      final cubit = await signedIn(local: LocalWorkouts(finished: [finished]));
      cubit.storedWorkoutChanged(
        'u1',
        'w0',
        deleted: true,
        staleStats: const {},
      );
      expect(keptLocal().finished, isEmpty);
      // The confirmation in flight then finds it gone.
      stored.complete(const Ok(false));
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(cubit.state.restored, isNull);
      await cubit.close();
    });

    test('a rebuild crossed by an edit is done again', () async {
      final firstRead = Completer<Result<ExerciseWorkouts>>();
      var reads = 0;
      when(() => repository.workoutsWith('u1', 'squat')).thenAnswer((_) {
        reads++;
        return reads == 1
            ? firstRead.future
            : Future.value(const Ok((workouts: [], complete: true)));
      });
      final cubit = await signedIn(
        local: const LocalWorkouts(staleStats: {'squat'}),
      );
      expect(reads, 1);
      // The edit's batch starts while the first rebuild has read.
      cubit.storedWorkoutChanged(
        'u1',
        'w0',
        deleted: false,
        staleStats: const {'squat'},
      );
      firstRead.complete(const Ok((workouts: [], complete: true)));
      await pumpEventQueue();
      // Its write may land after the edit's: a second rebuild follows.
      expect(reads, 2);
      verify(() => repository.saveStats('u1', 'squat', null)).called(2);
      expect(keptLocal().staleStats, isEmpty);
      await cubit.close();
    });

    test('a rebuild crossed by a finish is done again after it', () async {
      final firstRead = Completer<Result<ExerciseWorkouts>>();
      var reads = 0;
      when(() => repository.workoutsWith('u1', 'squat')).thenAnswer((_) {
        reads++;
        return reads == 1
            ? firstRead.future
            : Future.value(const Ok((workouts: [], complete: true)));
      });
      when(() => repository.getStats('u1', ['squat'])).thenAnswer(
        (_) async => const Ok({'squat': (stats: null, current: true)}),
      );
      final cubit = await signedIn(
        draft: saved,
        local: LocalWorkouts(draft: saved, staleStats: const {'squat'}),
      );
      await cubit.finish();
      firstRead.complete(const Ok((workouts: [], complete: true)));
      await pumpEventQueue();
      expect(reads, 2);
      expect(keptLocal().staleStats, isEmpty);
      await cubit.close();
    });

    group('during a finish', () {
      late Completer<Result<Map<String, StatsRead>>> read;

      setUp(() {
        read = Completer();
        when(() => repository.getStats('u1', ['squat']))
            .thenAnswer((_) => read.future);
      });

      test('keep their stale stats and what they deleted', () async {
        when(() => repository.isStored('u1', any()))
            .thenAnswer((_) => Completer<Result<bool>>().future);
        final deleted = workout('w2', [
          exercise('bench', [lift(60, 5)]),
        ], finishedAt: end);
        final cubit = await signedIn(
          local: LocalWorkouts(draft: saved, finished: [deleted]),
        );
        final finishing = cubit.finish();
        cubit.storedWorkoutChanged(
          'u1',
          'w2',
          deleted: true,
          staleStats: const {'bench'},
        );
        read.complete(const Ok({'squat': (stats: null, current: true)}));
        await finishing;
        final local = keptLocal();
        expect(local.staleStats, {'bench'});
        expect([for (final w in local.finished) w.id], [saved.id]);
        await cubit.close();
      });

      test('are rebuilt only once it wrote the stats it read '
          'before', () async {
        final cubit = await signedIn(draft: saved);
        final finishing = cubit.finish();
        cubit.storedWorkoutChanged(
          'u1',
          'w2',
          deleted: true,
          staleStats: const {'squat'},
        );
        await pumpEventQueue();
        verifyNever(() => repository.workoutsWith(any(), any()));
        read.complete(const Ok({'squat': (stats: null, current: true)}));
        await finishing;
        await pumpEventQueue();
        verify(() => repository.workoutsWith('u1', 'squat')).called(1);
        expect(keptLocal().staleStats, isEmpty);
        await cubit.close();
      });

      test('are rebuilt when it failed', () async {
        final cubit = await signedIn(draft: saved);
        final finishing = cubit.finish();
        cubit.storedWorkoutChanged(
          'u1',
          'w2',
          deleted: true,
          staleStats: const {'squat'},
        );
        read.complete(const Err(NetworkFailure()));
        await finishing;
        await pumpEventQueue();
        expect(cubit.state.status, WorkoutStatus.active);
        verify(() => repository.workoutsWith('u1', 'squat')).called(1);
        await cubit.close();
      });
    });

    test('another user\'s change is ignored', () async {
      final cubit = await signedIn();
      cubit.storedWorkoutChanged(
        'u2',
        'w0',
        deleted: false,
        staleStats: const {'squat'},
      );
      await pumpEventQueue();
      verifyNever(() => repository.workoutsWith(any(), any()));
      await cubit.close();
    });
  });

  group('workout screen', () {
    const first = (exercise: 0, set: 0);
    const second = (exercise: 0, set: 1);

    /// Squat, two sets of 5–12 at 100 kg, a program rest of 90 s.
    Future<ActiveWorkoutCubit> legsDay() async {
      final cubit = await signedIn();
      await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
      return cubit;
    }

    Future<void> lastTime(List<WorkoutSet> sets) async {
      stats['squat']!.add(
        applyWorkout(null, workout('w0', [exercise('squat', sets)]), 'squat'),
      );
      await pumpEventQueue();
    }

    group('progression', () {
      ProgressionCard? card(ActiveWorkoutCubit cubit) =>
          cubit.progressionCard(0);

      test(
        'offers one step up once every set hit the top of the range',
        () async {
          final cubit = await legsDay();
          await lastTime([lift(100, 12), lift(97.5, 12)]);
          final offer = cubit.state.offers['squat']!;
          expect([for (final s in offer.target.sets) s.weightKg], [102.5, 100]);
          expect(offer.target.reason, ProgressionReason.stepUp);
          expect(offer.step, (kg: 2.5, source: StepSource.equipment));
          expect(card(cubit)!.kind, ProgressionCardKind.suggest);
          await cubit.close();
        },
      );

      test('uses the step the user picked for the exercise', () async {
        final cubit = await signedIn(steps: const {'squat': 1.25});
        await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
        await lastTime([lift(100, 12), lift(100, 12)]);
        expect(cubit.state.offers['squat']!.step.kg, 1.25);
        expect(cubit.state.offers['squat']!.automatic.kg, 2.5);
        await cubit.close();
      });

      test('saves a picked step, and Automatic removes it', () async {
        final cubit = await legsDay();
        await cubit.pickProgressionStep(0, 2);
        await cubit.pickProgressionStep(0, null);
        expect(pickedSteps, [('squat', 2.0), ('squat', null)]);
        await cubit.close();
      });

      test('tells when a pick could not be saved', () async {
        final cubit = await legsDay();
        expect(await cubit.pickProgressionStep(0, 2), isTrue);
        stepFails = true;
        expect(await cubit.pickProgressionStep(0, 5), isFalse);
        await cubit.close();
      });

      test(
        'are made again when the catalogue changes, not for a tick',
        () async {
          final cubit = await legsDay();
          await lastTime([lift(100, 12), lift(100, 12)]);
          final offers = cubit.state.offers;
          expect(offers['squat']!.step.kg, 2.5);
          cubit.toggleDone(first);
          expect(identical(cubit.state.offers, offers), isTrue);

          catalogueState = CatalogueReady([
            move('squat', equipment: const [Equipment.dumbbell]),
          ]);
          catalogueStates.add(catalogueState);
          await pumpEventQueue();
          expect(cubit.state.offers['squat']!.step.kg, 2);
          await cubit.close();
        },
      );

      test('has no offer without a last workout', () async {
        final cubit = await legsDay();
        expect(cubit.state.offers, isEmpty);
        expect(card(cubit), isNull);
        await cubit.close();
      });

      test('has none while off', () async {
        final cubit = await signedIn(progression: ProgressionMode.off);
        await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
        await lastTime([lift(100, 12), lift(100, 12)]);
        expect(cubit.state.offers, isEmpty);
        expect(card(cubit), isNull);
        await cubit.close();
      });

      test('Use fills the working sets not done, then the card goes', () async {
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        cubit
          ..toggleDone(first)
          ..useProgression(0);
        final sets = cubit.state.workout!.exercises[0].sets;
        expect([for (final s in sets) s.weightKg], [100, 102.5]);
        expect([for (final s in sets) s.reps], [12, 5]);
        expect(card(cubit), isNull);
        await cubit.close();
      });

      test('Not today hides it for the exercise in this workout', () async {
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        expect(card(cubit), isNotNull);
        cubit.hideProgression(0);
        expect(card(cubit), isNull);
        await cubit.close();
      });

      test('the card goes once no working set is left to do', () async {
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        cubit
          ..toggleDone(first)
          ..toggleDone(second);
        expect(card(cubit), isNull);
        await cubit.close();
      });

      test('Not today is forgotten with the workout', () async {
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        cubit.hideProgression(0);
        await cubit.discard();
        await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
        expect(card(cubit)!.kind, ProgressionCardKind.suggest);
        await cubit.close();
      });

      test('what the user did is kept with the workout', () async {
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        cubit.hideProgression(0);
        cubit.undoProgression(0);
        cubit.dismissProgressionLock();
        final choices = keptLocal().progression;
        expect(choices.hidden, {'squat'});
        expect(choices.undone, {'squat'});
        expect(choices.lockDismissed, isTrue);
        await cubit.close();
      });

      test('and brought back with it after a restart', () async {
        final draft = Workout(
          id: 'w9',
          startedAt: now,
          name: 'Legs',
          exercises: [
            exercise('squat', [
              lift(100, 5, done: false),
              lift(100, 5, done: false),
            ]).copyWith(goal: () => item('squat', sets: 2, repMin: 5)),
          ],
        );
        const choices = ProgressionChoices(workoutId: 'w9', hidden: {'squat'});
        final cubit = await signedIn(
          local: LocalWorkouts(draft: draft, progression: choices),
        );
        await lastTime([lift(100, 12), lift(100, 12)]);
        expect(cubit.state.choices.hidden, {'squat'});
        expect(cubit.state.offers['squat'], isNotNull);
        expect(cubit.progressionCard(0), isNull);
        await cubit.close();
      });

      group('auto-fill', () {
        Future<ActiveWorkoutCubit> autofill() async {
          final cubit = await signedIn(progression: ProgressionMode.autofill);
          await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
          await lastTime([lift(100, 12), lift(100, 12)]);
          return cubit;
        }

        test('suggests the target and says so', () async {
          final cubit = await autofill();
          expect(card(cubit)!.kind, ProgressionCardKind.autofilled);
          expect(cubit.state.suggestion(first).weightKg, 102.5);
          expect(cubit.state.suggestion(first).reps, 5);
          expect(cubit.state.lastTime(first)!.weightKg, 100);
          await cubit.close();
        });

        test('Undo gives last time\'s suggestion back', () async {
          final cubit = await autofill();
          cubit.undoProgression(0);
          expect(card(cubit), isNull);
          expect(cubit.state.suggestion(first).weightKg, 100);
          await cubit.close();
        });
      });

      group('the same values by Use and by auto-fill', () {
        final range = Program(
          id: 'p3',
          name: 'Range',
          days: [
            ProgramDay(items: [item('squat', sets: 3, repMin: 8, repMax: 10)]),
          ],
        );

        Future<ActiveWorkoutCubit> start(ProgressionMode mode) async {
          final cubit = await signedIn(progression: mode);
          await cubit.startProgramDay(range, 0, name: 'Range', language: 'en');
          await lastTime([lift(100, 10), lift(100, 9), lift(100, 7)]);
          return cubit;
        }

        test('Use gives 10, 10 and 8 reps', () async {
          final cubit = await start(ProgressionMode.suggest);
          cubit.useProgression(0);
          final sets = cubit.state.workout!.exercises[0].sets;
          expect([for (final s in sets) s.reps], [10, 10, 8]);
          await cubit.close();
        });

        test(
          'auto-fill suggests them, also after earlier sets are done',
          () async {
            final cubit = await start(ProgressionMode.autofill);
            const third = (exercise: 0, set: 2);
            expect(cubit.state.suggestion(second).reps, 10);
            cubit
              ..toggleDone(first)
              ..toggleDone(second);
            expect(cubit.state.suggestion(third).reps, 8);
            expect(
              [for (final s in cubit.state.workout!.exercises[0].sets) s.reps],
              [10, 10, null],
            );
            await cubit.close();
          },
        );
      });

      group('for a free user', () {
        Future<ActiveWorkoutCubit> free() async {
          premium = false;
          final cubit = await signedIn();
          await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
          await lastTime([lift(100, 12), lift(100, 12)]);
          return cubit;
        }

        test('is the locked card and never fills', () async {
          final cubit = await free();
          expect(card(cubit)!.kind, ProgressionCardKind.locked);
          expect(cubit.state.suggestion(first).weightKg, 100);
          await cubit.close();
        });

        test('even with auto-fill chosen', () async {
          premium = false;
          final cubit = await signedIn(progression: ProgressionMode.autofill);
          await cubit.startProgramDay(legs, 0, name: 'Legs', language: 'en');
          await lastTime([lift(100, 12), lift(100, 12)]);
          expect(card(cubit)!.kind, ProgressionCardKind.locked);
          expect(cubit.state.suggestion(first).weightKg, 100);
          await cubit.close();
        });

        test(
          'closing it hides it on every exercise until the next workout',
          () async {
            premium = false;
            final cubit = await signedIn();
            final both = Program(
              id: 'p2',
              name: 'Both',
              days: [
                ProgramDay(items: [item('squat', sets: 2), item('bench')]),
              ],
            );
            await cubit.startProgramDay(both, 0, name: 'Both', language: 'en');
            for (final id in ['squat', 'bench']) {
              stats.putIfAbsent(id, StreamController<ExerciseStats?>.broadcast);
              stats[id]!.add(
                applyWorkout(
                  null,
                  workout('w0', [
                    exercise(id, [lift(100, 12)]),
                  ]),
                  id,
                ),
              );
            }
            await pumpEventQueue();
            expect(card(cubit)!.kind, ProgressionCardKind.locked);
            expect(cubit.progressionCard(1)!.kind, ProgressionCardKind.locked);
            cubit.dismissProgressionLock();
            expect(card(cubit), isNull);
            expect(cubit.progressionCard(1), isNull);
            await cubit.discard();
            await cubit.startProgramDay(both, 0, name: 'Both', language: 'en');
            expect(card(cubit)!.kind, ProgressionCardKind.locked);
            await cubit.close();
          },
        );
      });

      test('while Premium is unknown nothing is locked', () async {
        premium = null;
        final cubit = await legsDay();
        await lastTime([lift(100, 12), lift(100, 12)]);
        expect(card(cubit)!.kind, ProgressionCardKind.suggest);
        await cubit.close();
      });
    });

    group('rest of an exercise', () {
      test('follows the program until changed for this workout', () async {
        final cubit = await legsDay();
        expect(cubit.exerciseRestS(0), 90);
        cubit.setExerciseRest(0, 120);
        expect(cubit.exerciseRestS(0), 120);
        cubit
          ..setWeight(first, '100', WeightUnit.kg)
          ..setReps(first, '5')
          ..toggleDone(first);
        expect(cubit.state.rest!.endsAt, now.add(const Duration(seconds: 120)));
        await pumpEventQueue();
        expect(kept()!.exercises[0].restS, 120);
        await cubit.close();
      });

      test('a group\'s is its last exercise\'s', () async {
        final cubit = await legsDay();
        cubit
          ..addExercises([bench], 'en')
          ..linkWithNext(0)
          ..setExerciseRest(0, 150);
        final exercises = cubit.state.workout!.exercises;
        expect((exercises[0].restS, exercises[1].restS), (null, 150));
        expect(cubit.exerciseRestS(0), 150);
        await cubit.close();
      });

      test('no round rest while the rest timer is off', () async {
        final cubit = await legsDay();
        expect(cubit.roundRestS(0), 90);
        settings.add(
          const UserSettings(
            weightUnit: WeightUnit.kg,
            lengthUnit: LengthUnit.cm,
            restTimer: RestTimerSettings(enabled: false),
          ),
        );
        await pumpEventQueue();
        expect(cubit.roundRestS(0), isNull);
        await cubit.close();
      });
    });

    group('warm-up sets of an exercise', () {
      List<SetType> types(ActiveWorkoutCubit cubit) => [
        for (final s in cubit.state.workout!.exercises[0].sets) s.type,
      ];

      test('adds the scheme\'s, standard while off, and opens them', () async {
        final cubit = await legsDay();
        cubit.toggleWarmups(0);
        expect(types(cubit), [
          SetType.warmup,
          SetType.warmup,
          SetType.normal,
          SetType.normal,
        ]);
        expect(cubit.state.selection, first);
        await cubit.close();
      });

      test('removes the untouched ones, keeping one entered', () async {
        final cubit = await legsDay();
        cubit
          ..toggleWarmups(0)
          ..setWeight(second, '60', WeightUnit.kg)
          ..toggleWarmups(0);
        expect(types(cubit), [SetType.warmup, SetType.normal, SetType.normal]);
        expect(cubit.state.workout!.exercises[0].sets[0].weightKg, 60);
        await cubit.close();
      });
    });

    group('every set done', () {
      Future<ActiveWorkoutCubit> done() async {
        final cubit = await legsDay();
        cubit
          ..setWeight(first, '100', WeightUnit.kg)
          ..setReps(first, '5')
          ..toggleDone(first)
          ..toggleDone(second);
        return cubit;
      }

      test('a done set picked shows, also when the page opens anew', () async {
        final cubit = await done();
        expect(cubit.state.doneSetPicked, isFalse);
        cubit.selectSet(first);
        expect(cubit.state.doneSetPicked, isTrue);
        cubit.setEffort(first, const EffortStep.reserve(1));
        expect(cubit.state.doneSetPicked, isTrue);
        cubit.pageOpened();
        expect(cubit.state.doneSetPicked, isTrue);
        expect(cubit.state.selection, first);
        await cubit.close();
      });

      test('no row is open until a done set is picked', () async {
        final cubit = await legsDay();
        expect(cubit.state.openSet, first);
        await cubit.close();

        final finished = await done();
        expect(finished.state.openSet, isNull);
        finished.selectSet(first);
        expect(finished.state.openSet, first);
        await finished.close();
      });

      test('a set to do again ends it', () async {
        final cubit = await done();
        cubit
          ..selectSet(first)
          ..toggleDone(first);
        expect(cubit.state.doneSetPicked, isFalse);
        await cubit.close();
      });

      test('picking while sets are left is no done set picked', () async {
        final cubit = await legsDay();
        cubit.selectSet(second);
        expect(cubit.state.doneSetPicked, isFalse);
        await cubit.close();
      });
    });
  });

  group('left open', () {
    final lastSet = now.add(const Duration(minutes: 52));
    final draft = Workout(
      id: 'w1',
      startedAt: now,
      name: 'Legs',
      exercises: [
        exercise('squat', [lift(100, 5), const WorkoutSet()]),
      ],
    );
    final untouched = Workout(
      id: 'w1',
      startedAt: now,
      name: 'Legs',
      exercises: [
        exercise('squat', [lift(100, 5, done: false)]),
      ],
    );

    /// The notice last scheduled.
    EndNotice scheduled() {
      final captured = verify(
        () => endNotice.schedule(
          captureAny(),
          title: captureAny(named: 'title'),
          body: captureAny(named: 'body'),
        ),
      ).captured;
      final [at, title, body] = captured.sublist(captured.length - 3);
      return (at: at as DateTime, title: title as String, body: body as String);
    }

    test('a ticked set moves the notice to four hours after it', () async {
      final cubit = await signedIn(draft: untouched);
      clock = lastSet;
      cubit.toggleDone((exercise: 0, set: 0));
      final notice = scheduled();
      expect(notice.at, lastSet.add(workoutIdleLimit));
      expect(notice.title, 'ended');
      expect(notice.body, '52');
      expect(keptLocal().lastSetAt, lastSet);
      await cubit.close();
    });

    test('with no set done it is announced as removed, four hours from '
        'its start', () async {
      final cubit = await signedIn(draft: untouched);
      final notice = scheduled();
      expect(notice.at, now.add(workoutIdleLimit));
      expect(notice.title, 'removed');
      await cubit.close();
    });

    test('past its time it ends at its last set, and its summary is '
        'marked', () async {
      clock = lastSet.add(workoutIdleLimit + const Duration(minutes: 5));
      final cubit = await signedIn(
        local: LocalWorkouts(draft: draft, lastSetAt: lastSet),
      );
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.finished);
      expect(cubit.state.selfEnded, isTrue);
      expect(cubit.state.workout!.finishedAt, lastSet);
      expect(
        telemetry.events
            .firstWhere((event) => event.$1 == 'workout_complete')
            .$2['self_ended'],
        'true',
      );
      // The notice that told the user stays.
      verifyNever(endNotice.cancel);
      cubit.summaryShown();
      expect(cubit.state.selfEnded, isFalse);
      await cubit.close();
    });

    test('done sets whose time an older version did not note stay, and '
        'count from now', () async {
      clock = now.add(const Duration(hours: 20));
      final cubit = await signedIn(draft: draft);
      expect(cubit.state.status, WorkoutStatus.active);
      expect(scheduled().at, clock.add(workoutIdleLimit));
      clock = clock.add(workoutIdleLimit);
      cubit.appShown();
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.finished);
      await cubit.close();
    });

    group('a program day, the programs not there yet,', () {
      final day = Workout(
        id: 'w1',
        startedAt: now,
        programId: 'p1',
        dayIndex: 0,
        name: 'Legs',
        exercises: draft.exercises,
      );
      late StreamController<ProgramListState> arriving;

      setUp(() {
        clock = lastSet.add(workoutIdleLimit);
        arriving = StreamController<ProgramListState>.broadcast();
        when(() => store.load('u1')).thenAnswer(
          (_) async => Ok(LocalWorkouts(draft: day, lastSetAt: lastSet)),
        );
        whenListen(
          programs,
          arriving.stream,
          initialState: const ProgramListState(),
        );
      });

      tearDown(() => arriving.close());

      void arrive(ProgramListState state) {
        when(() => programs.state).thenReturn(state);
        arriving.add(state);
      }

      List<Object?> advances() => verify(
        () => repository.saveWorkout(
          'u1',
          any(),
          any(),
          advance: captureAny(named: 'advance'),
        ),
      ).captured;

      void neverStored() => verifyNever(
        () => repository.saveWorkout(
          any(),
          any(),
          any(),
          advance: any(named: 'advance'),
        ),
      );

      test('waits for them and moves its program on', () {
        onFakeTime(build, (async, cubit) {
          users.add(alice);
          async.elapse(const Duration(seconds: 2));
          neverStored();
          expect(cubit.state.status, WorkoutStatus.finishing);

          arrive(
            ProgramListState(
              status: ProgramListStatus.ready,
              programs: [legs],
              active: active,
            ),
          );
          async.flushMicrotasks();
          expect((advances().single! as ActiveProgram).nextDayIndex, 1);
          expect(cubit.state.status, WorkoutStatus.finished);
          expect(cubit.state.workout!.finishedAt, lastSet);
        });
      });

      test('is stored without them after a while', () {
        onFakeTime(build, (async, cubit) {
          users.add(alice);
          async.elapse(
            ActiveWorkoutCubit.programsWait - const Duration(milliseconds: 1),
          );
          neverStored();
          async.elapse(const Duration(milliseconds: 1));
          expect(advances(), [null]);
          expect(cubit.state.summary!.programUnknown, isTrue);
        });
      });

      test('is stored without them at once when they fail', () {
        onFakeTime(build, (async, cubit) {
          users.add(alice);
          async.flushMicrotasks();
          arrive(const ProgramListState(status: ProgramListStatus.failure));
          async.flushMicrotasks();
          expect(advances(), [null]);
        });
      });

      test('stays in progress on the device when the user leaves', () {
        onFakeTime(build, (async, cubit) {
          users.add(alice);
          async.flushMicrotasks();
          users.add(null);
          async.elapse(ActiveWorkoutCubit.programsWait);
          neverStored();
          verifyNever(() => store.save(any(), any()));
          expect(cubit.state.status, WorkoutStatus.none);
        });
      });

      test('offers no day changes while the catalogue is not there', () {
        catalogueState = const CatalogueLoading();
        onFakeTime(build, (async, cubit) {
          users.add(alice);
          async.flushMicrotasks();
          arrive(
            ProgramListState(
              status: ProgramListStatus.ready,
              programs: [legs],
              active: active,
            ),
          );
          async.flushMicrotasks();
          expect(cubit.state.status, WorkoutStatus.finished);
          expect(cubit.state.dayChanges, isNull);
        });
      });
    });

    test('past its time with no set done it is thrown away', () async {
      clock = now.add(workoutIdleLimit);
      final cubit = await signedIn(draft: untouched);
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.none);
      expect(kept(), isNull);
      verifyNever(
        () => repository.saveWorkout(
          any(),
          any(),
          any(),
          advance: any(named: 'advance'),
        ),
      );
      await cubit.close();
    });

    test('ends when the app shows after its time passed', () async {
      final cubit = await signedIn(
        local: LocalWorkouts(draft: draft, lastSetAt: lastSet),
      );
      expect(cubit.state.status, WorkoutStatus.active);
      clock = lastSet.add(workoutIdleLimit);
      cubit.appShown();
      await pumpEventQueue();
      expect(cubit.state.status, WorkoutStatus.finished);
      expect(cubit.state.workout!.finishedAt, lastSet);
      await cubit.close();
    });

    test('finished by hand, the notice is cancelled and nothing is '
        'marked', () async {
      final cubit = await signedIn(
        local: LocalWorkouts(draft: draft, lastSetAt: lastSet),
      );
      clock = end;
      await cubit.finish();
      expect(cubit.state.selfEnded, isFalse);
      verify(endNotice.cancel).called(1);
      await cubit.close();
    });
  });
}
