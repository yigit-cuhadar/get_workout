import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/calculators/domain/calculators_usecases.dart';
import 'package:get_workout/features/exercises/domain/exercise.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/programs/domain/program_repository.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/settings/domain/settings_repository.dart';
import 'package:get_workout/features/settings/domain/settings_usecases.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_end_notice.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/domain/workout_usecases.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/workout_editor.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../../fake_analytics.dart';
import '../../features/programs/fixtures.dart' show FixedPremium;
import '../../loaded_settings.dart';
import 'fixtures.dart';

class _Auth extends Mock implements AuthRepository {}

class _Store extends Mock implements LocalWorkoutStore {}

class _Workouts extends Mock implements WorkoutRepository {}

class _Programs extends Mock implements ProgramRepository {}

class _Settings extends Mock implements SettingsRepository {}

class _EndNotice extends Mock implements WorkoutEndNotice {}

class _ProgramList extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class _Catalogue extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

void main() {
  const alice = AuthUser(id: 'u1', isAnonymous: true);
  final now = DateTime(2026, 12, 1, 9);
  final plank = move('plank', type: LoggingType.duration);
  const sidePlank = Exercise(
    id: 'side',
    loggingType: LoggingType.duration,
    mechanic: Mechanic.isolation,
    laterality: Laterality.unilateral,
    level: Level.beginner,
    force: Force.push,
    movementPattern: MovementPattern.squat,
    position: Position.standing,
    equipment: [Equipment.bodyweight],
    mainMuscles: [Muscle.quads],
    family: 'side',
    familyRank: 1,
    defaultRestS: 45,
    popularity: 1,
    l10n: {'en': ExerciseText(name: 'Side plank')},
  );
  final loaded = move('loaded', type: LoggingType.weightDuration);
  const first = (exercise: 0, set: 0);
  const second = (exercise: 0, set: 1);

  late AuthUsers users;
  late _Store store;
  late _Workouts repository;
  late _Settings settingsRepository;
  late StreamController<UserSettings> settings;
  late _EndNotice endNotice;
  var clock = now;

  setUpAll(() {
    registerFallbackValue(const LocalWorkouts());
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    clock = now;
    users = AuthUsers();
    store = _Store();
    repository = _Workouts();
    settingsRepository = _Settings();
    settings = StreamController<UserSettings>.broadcast();
    endNotice = _EndNotice();
    when(
      () => endNotice.schedule(
        any(),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(endNotice.cancel).thenAnswer((_) async => const Ok(null));
    when(() => store.save(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.watchStats(any(), any()))
        .thenAnswer((_) => const Stream.empty());
    when(() => settingsRepository.watchSettings(any()))
        .thenAnswer((_) => settings.stream);
  });

  tearDown(() async {
    await users.close();
    await settings.close();
  });

  WorkoutExercise timed(
    Exercise exercise, {
    int sets = 2,
    int? goalS = 60,
    LoggingType? type,
  }) => WorkoutExercise(
    exerciseId: exercise.id,
    name: exercise.id,
    loggingType: type ?? exercise.loggingType,
    sets: [for (var i = 0; i < sets; i++) const WorkoutSet()],
    goal: goalS == null ? null : item(exercise.id, durationS: goalS),
  );

  Future<ActiveWorkoutCubit> start(
    List<WorkoutExercise> exercises,
    List<Exercise> catalogue, {
    LocalWorkouts? kept,
  }) async {
    final draft = workout('w1', exercises, startedAt: now);
    when(() => store.load('u1'))
        .thenAnswer((_) async => Ok(kept ?? LocalWorkouts(draft: draft)));
    final auth = _Auth();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    final cubitCatalogue = _Catalogue();
    when(() => cubitCatalogue.state).thenReturn(CatalogueReady(catalogue));
    when(() => cubitCatalogue.stream).thenAnswer((_) => const Stream.empty());
    final programs = _ProgramList();
    when(() => programs.state).thenReturn(const ProgramListState());
    final cubit = ActiveWorkoutCubit(
      analytics: fakeAnalytics(RecordingTelemetry()),
      watchAuthUser: WatchAuthUser(auth),
      loadLocal: LoadLocalWorkouts(store),
      keepLocal: KeepLocalWorkouts(store),
      newWorkoutId: NewWorkoutId(repository),
      watchStats: WatchExerciseStats(repository),
      finishWorkout: FinishWorkout(repository, clock: () => clock),
      scheduleEndNotice: ScheduleWorkoutEndNotice(endNotice),
      cancelEndNotice: CancelWorkoutEndNotice(endNotice),
      endText: (_, _) => (title: '', body: ''),
      confirmStored: ConfirmStoredWorkout(repository),
      rebuildStats: RebuildExerciseStats(repository),
      saveAsProgram: SaveWorkoutAsProgram(SaveProgram(_Programs())),
      updateProgramDay: UpdateProgramDay(SaveProgram(_Programs())),
      programs: programs,
      catalogue: cubitCatalogue,
      settingsCubit: settingsOver(settingsRepository, auth),
      saveStep: SaveProgressionStep(settingsRepository),
      watchPremium: const WatchPremium(FixedPremium(true)),
      loadPlates: const LoadPlates(),
      clock: () => clock,
    );
    users.add(alice);
    await pumpEventQueue();
    settings.add(
      const UserSettings(
        weightUnit: WeightUnit.kg,
        lengthUnit: LengthUnit.cm,
        restTimer: RestTimerSettings(defaultS: 75),
        warmups: WarmupSettings(scheme: WarmupScheme.off),
      ),
    );
    await pumpEventQueue();
    return cubit;
  }

  void after(int seconds) => clock = now.add(Duration(seconds: seconds));

  LocalWorkouts keptLocal() =>
      verify(() => store.save('u1', captureAny())).captured.last
          as LocalWorkouts;

  group('starting', () {
    test('begins its wait, with the goal, and keeps it', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      expect(
        cubit.state.stopwatch,
        SetStopwatch(exerciseId: 'plank', set: first, begunAt: now, goalS: 60),
      );
      await pumpEventQueue();
      expect(keptLocal().stopwatch, cubit.state.stopwatch);
      await cubit.close();
    });

    test('a one-sided exercise starts with its right side', () async {
      final cubit = await start([timed(sidePlank)], [sidePlank]);
      cubit.startStopwatch(first);
      expect(cubit.state.stopwatch!.unilateral, isTrue);
      expect(cubit.state.stopwatch!.side, StopwatchSide.right);
      await cubit.close();
    });

    test('a set without a program goal has none', () async {
      final cubit = await start([timed(plank, goalS: null)], [plank]);
      cubit.startStopwatch(first);
      expect(cubit.state.stopwatch!.goalS, isNull);
      await cubit.close();
    });

    test('only for a set of a duration exercise still to do, one at a '
        'time', () async {
      final reps = timed(
        move('squat'),
        type: LoggingType.weightReps,
      ).copyWith(sets: [const WorkoutSet(), const WorkoutSet()]);
      final cubit = await start([timed(plank), reps], [plank]);
      cubit.startStopwatch((exercise: 1, set: 0));
      expect(cubit.state.stopwatch, isNull);
      cubit.startStopwatch((exercise: 0, set: 5));
      expect(cubit.state.stopwatch, isNull);

      cubit.startStopwatch(first);
      cubit.startStopwatch(second);
      expect(cubit.state.stopwatch!.set, first);
      await cubit.close();
    });

    test('ends a running rest and the question that waits', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit
        ..addExercises([sidePlank], 'en')
        ..setDuration(first, '30')
        ..toggleDone(first)
        ..setDuration(second, '30')
        ..toggleDone(second);
      expect(cubit.state.rest, isNotNull);
      expect(cubit.state.questionRef, second);

      cubit.startStopwatch((exercise: 1, set: 0));

      expect(cubit.state.rest, isNull);
      expect(cubit.state.questionRef, isNull);
      expect(cubit.state.asking, [0]);
      expect(cubit.state.entryWaitsForRest, isFalse);
      await cubit.close();
    });
  });

  group('pausing', () {
    test('freezes it and resuming goes on', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      after(13);
      cubit.pauseStopwatch();
      expect(cubit.state.stopwatch!.isPaused, isTrue);
      after(33);
      cubit.resumeStopwatch();
      expect(cubit.state.stopwatch!.isPaused, isFalse);
      expect(
        cubit.state.stopwatch!.elapsed(clock),
        const Duration(seconds: 10),
      );
      await pumpEventQueue();
      expect(keptLocal().stopwatch, cubit.state.stopwatch);
      await cubit.close();
    });
  });

  group('a press that waited for the app', () {
    test('applies at the time it was pressed', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      // Pause at 3 + 10 s, resume 20 s later, stop 15 s after that, all
      // heard of only at 3 + 200 s.
      after(3 + 200);
      cubit.pauseStopwatch(at: now.add(const Duration(seconds: 13)));
      cubit.resumeStopwatch(at: now.add(const Duration(seconds: 33)));
      cubit.stopStopwatch(at: now.add(const Duration(seconds: 48)));

      final set = cubit.state.workout!.exercises.single.sets.first;
      expect(set.durationS, 25);
      expect(set.done, isTrue);
      await cubit.close();
    });

    test('one from the future counts as now', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      after(3 + 30);
      cubit.stopStopwatch(at: now.add(const Duration(hours: 1)));
      expect(cubit.state.workout!.exercises.single.sets.first.durationS, 30);
      await cubit.close();
    });

    test('a stop older than a day still logs, at the longest set', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      after(3 + 2 * 86400);
      cubit.stopStopwatch(at: clock);
      final set = cubit.state.workout!.exercises.single.sets.first;
      expect(set.durationS, 86400);
      expect(set.done, isTrue);
      await cubit.close();
    });
  });

  group('swapping the exercise', () {
    test('ends it', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      cubit.edit(
        (workout) => workout.copyWith(
          exercises: [workout.exercises.single.copyWith(exerciseId: 'other')],
        ),
      );
      expect(cubit.state.stopwatch, isNull);
      await cubit.close();
    });
  });

  group('stopping', () {
    test('writes the seconds to the set, ticks it and starts the '
        'rest', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      after(3 + 41);
      cubit.stopStopwatch();

      final set = cubit.state.workout!.exercises.single.sets.first;
      expect(set.durationS, 41);
      expect(set.done, isTrue);
      expect(cubit.state.stopwatch, isNull);
      expect(
        cubit.state.rest,
        Rest(endsAt: clock.add(const Duration(seconds: 90)), after: first),
      );
      expect(cubit.state.asking, isEmpty);
      await pumpEventQueue();
      expect(keptLocal().stopwatch, isNull);
      await cubit.close();
    });

    test('in the wait, or before a second counted, logs nothing', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      after(2);
      cubit.stopStopwatch();
      expect(cubit.state.stopwatch, isNull);
      expect(cubit.state.workout!.exercises.single.sets.first.done, isFalse);
      expect(
        cubit.state.workout!.exercises.single.sets.first.durationS,
        isNull,
      );
      expect(cubit.state.rest, isNull);
      await cubit.close();
    });

    test('a second Stop in the switch keeps the right side', () async {
      final cubit = await start([timed(sidePlank)], [sidePlank]);
      cubit.startStopwatch(first);
      after(3 + 30);
      cubit.stopStopwatch();
      expect(cubit.state.stopwatch!.rightS, 30);

      after(3 + 30 + 2);
      cubit.stopStopwatch();
      expect(cubit.state.stopwatch!.side, StopwatchSide.left);
      expect(cubit.state.stopwatch!.rightS, 30);
      expect(cubit.state.workout!.exercises.single.sets.first.done, isFalse);

      after(3 + 30 + 5 + 18);
      cubit.stopStopwatch();
      expect(cubit.state.workout!.exercises.single.sets.first.durationS, 18);
      await cubit.close();
    });

    test('a one-sided exercise goes to its left side, then logs the shorter '
        'side', () async {
      final cubit = await start([timed(sidePlank)], [sidePlank]);
      cubit.startStopwatch(first);
      after(3 + 30);
      cubit.stopStopwatch();
      expect(cubit.state.stopwatch!.side, StopwatchSide.left);
      expect(cubit.state.stopwatch!.rightS, 30);
      expect(cubit.state.workout!.exercises.single.sets.first.done, isFalse);

      after(3 + 30 + 5 + 22);
      cubit.stopStopwatch();
      final set = cubit.state.workout!.exercises.single.sets.first;
      expect(set.durationS, 22);
      expect(set.done, isTrue);
      expect(cubit.state.stopwatch, isNull);
      await cubit.close();
    });

    test(
      'a set that cannot be ticked keeps the seconds and is marked',
      () async {
        final cubit = await start([timed(loaded, goalS: null)], [loaded]);
        cubit
          ..startStopwatch(first)
          ..selectSet(second);
        after(3 + 20);
        cubit.stopStopwatch();

        final set = cubit.state.workout!.exercises.single.sets.first;
        expect(set.durationS, 20);
        expect(set.done, isFalse);
        expect(cubit.state.invalidSet, first);
        expect(cubit.state.openSet, first);
        expect(cubit.state.stopwatch, isNull);
        await cubit.close();
      },
    );
  });

  group('edits and the workout', () {
    test('ticking its set by hand ends it', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      cubit.setDuration(first, '30');
      expect(cubit.state.stopwatch, isNotNull);
      cubit.toggleDone(first);
      expect(cubit.state.stopwatch, isNull);
      await cubit.close();
    });

    test('moving sets about ends it', () async {
      final cubit = await start([timed(plank, sets: 3)], [plank]);
      cubit.startStopwatch(second);
      cubit.removeSet(first);
      expect(cubit.state.stopwatch, isNull);
      await cubit.close();
    });

    test('discarding the workout ends it', () async {
      final cubit = await start([timed(plank)], [plank]);
      cubit.startStopwatch(first);
      await cubit.discard();
      expect(cubit.state.stopwatch, isNull);
      await pumpEventQueue();
      expect(keptLocal().stopwatch, isNull);
      await cubit.close();
    });

    test('is restored after a restart, as kept', () async {
      final draft = workout('w1', [timed(plank)], startedAt: now);
      final running = SetStopwatch(
        exerciseId: 'plank',
        set: first,
        begunAt: now.subtract(const Duration(seconds: 20)),
        goalS: 60,
      );
      final cubit = await start(
        [timed(plank)],
        [plank],
        kept: LocalWorkouts(draft: draft, stopwatch: running),
      );
      expect(cubit.state.stopwatch, running);
      await cubit.close();
    });
  });
}
