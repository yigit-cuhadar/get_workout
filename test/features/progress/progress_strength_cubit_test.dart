import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/domain/exercise.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/progress/domain/progress_usecases.dart';
import 'package:get_workout/features/progress/presentation/progress_strength_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../programs/fixtures.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class MockCatalogueCubit extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

void main() {
  const alice = AuthUser(id: 'u1', isAnonymous: true);
  const bob = AuthUser(id: 'u2', isAnonymous: true);
  final squat = move('squat', name: 'Back Squat', popularity: 2);
  final bench = move('bench', name: 'Bench Press', popularity: 1);
  final curl = move('curl', name: 'Curl', popularity: 40);

  ExerciseStats best(double kg, DateTime date) => ExerciseStats(
    records: {
      RecordKind.bestE1rm: StatRecord(value: kg, date: date, workoutId: 'w'),
    },
    history: [HistoryPoint(date: date, workoutId: 'w', bestE1rmKg: kg)],
  );

  late StreamController<AuthUser?> users;
  late StreamController<Map<String, ExerciseStats>> stats;
  late StreamController<ExerciseCatalogueState> catalogueStates;
  late MockWorkoutRepository repository;
  late MockCatalogueCubit catalogue;
  late StreamController<SettingsState> settingsStates;
  late MockSettingsCubit settings;

  SettingsState settingsWith(String? pick, {bool loaded = true}) =>
      SettingsState(
        UserSettings.defaultsFor(null).withStrengthCardExercise(pick),
        loaded: loaded,
      );

  setUp(() {
    users = StreamController<AuthUser?>.broadcast();
    stats = StreamController<Map<String, ExerciseStats>>.broadcast();
    catalogueStates = StreamController<ExerciseCatalogueState>.broadcast();
    repository = MockWorkoutRepository();
    when(() => repository.watchAllStats(any())).thenAnswer((_) => stats.stream);
    catalogue = MockCatalogueCubit();
    whenListen(
      catalogue,
      catalogueStates.stream,
      initialState: CatalogueReady([squat, bench]),
    );
    settingsStates = StreamController<SettingsState>.broadcast();
    settings = MockSettingsCubit();
    whenListen(
      settings,
      settingsStates.stream,
      initialState: settingsWith(null),
    );
  });

  tearDown(() async {
    await users.close();
    await stats.close();
    await catalogueStates.close();
    await settingsStates.close();
  });

  ProgressStrengthCubit build() {
    final auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    return ProgressStrengthCubit(
      watchAuthUser: WatchAuthUser(auth),
      watchHighlights: WatchStrengthHighlights(
        repository,
        clock: () => DateTime(2026, 11, 13, 12),
      ),
      catalogue: catalogue,
      settings: settings,
    );
  }

  Future<void> signIn(AuthUser? user) async {
    users.add(user);
    await pumpEventQueue();
  }

  Future<void> show(Map<String, ExerciseStats> value) async {
    stats.add(value);
    await pumpEventQueue();
  }

  test('Automatic: the most popular trained in 8 weeks, named', () async {
    final cubit = build();
    await signIn(alice);
    expect(cubit.state.status, ProgressStrengthStatus.loading);
    await show({
      'squat': best(120, DateTime(2026, 11, 10)),
      'bench': best(90, DateTime(2026, 10, 1)),
    });

    expect(
      cubit.state,
      ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: const StrengthHighlight(
          exerciseId: 'bench',
          e1rmKg: 90,
          trend: [],
        ),
        exercise: bench,
        trained: true,
        choices: [
          StrengthChoice(exercise: bench, sessions: 1, mostPopular: true),
          StrengthChoice(exercise: squat, sessions: 1),
        ],
      ),
    );
    verify(() => repository.watchAllStats('u1')).called(1);
    await cubit.close();
  });

  test('a pick shows that exercise; the choices stay', () async {
    whenListen(
      settings,
      settingsStates.stream,
      initialState: settingsWith('squat'),
    );
    final cubit = build();
    await signIn(alice);
    await show({
      'squat': best(120, DateTime(2026, 11, 10)),
      'bench': best(90, DateTime(2026, 11, 1)),
    });

    expect(cubit.state.highlight?.exerciseId, 'squat');
    expect(cubit.state.exercise, squat);
    expect(cubit.state.picked, 'squat');
    expect(
      [for (final c in cubit.state.choices) c.exercise.id],
      ['bench', 'squat'],
    );

    settingsStates.add(settingsWith(null));
    await pumpEventQueue();
    expect(cubit.state.highlight?.exerciseId, 'bench');
    expect(cubit.state.picked, isNull);
    await cubit.close();
  });

  test(
    'a pick without stats, or not trained in 8 weeks, is automatic',
    () async {
      whenListen(
        settings,
        settingsStates.stream,
        initialState: settingsWith('gone'),
      );
      final cubit = build();
      await signIn(alice);
      await show({'bench': best(90, DateTime(2026, 11, 1))});
      expect(cubit.state.highlight?.exerciseId, 'bench');
      expect(cubit.state.picked, isNull);

      settingsStates.add(settingsWith('squat'));
      await show({
        'bench': best(90, DateTime(2026, 11, 1)),
        'squat': best(120, DateTime(2026, 8, 1)),
      });
      expect(cubit.state.highlight?.exerciseId, 'bench');
      expect(cubit.state.picked, isNull);
      await cubit.close();
    },
  );

  test('custom exercises come after the catalogue in the choices', () async {
    whenListen(
      catalogue,
      catalogueStates.stream,
      initialState: CatalogueReady([
        curl,
        Exercise.custom(
          id: 'custom_a',
          name: 'Mine',
          loggingType: LoggingType.weightReps,
          mainMuscles: const [Muscle.quads],
        ),
      ]),
    );
    final cubit = build();
    await signIn(alice);
    await show({
      'custom_a': best(70, DateTime(2026, 11, 12)),
      'curl': best(30, DateTime(2026, 11, 1)),
    });
    expect(
      [for (final c in cubit.state.choices) c.exercise.id],
      ['curl', 'custom_a'],
    );
    expect(cubit.state.highlight?.exerciseId, 'curl');
    await cubit.close();
  });

  test(
    'nothing in 8 weeks: the most recently trained, as before, no choices',
    () async {
      final cubit = build();
      await signIn(alice);
      await show({
        'squat': best(120, DateTime(2026, 7, 1)),
        'bench': best(90, DateTime(2026, 8, 10)),
      });
      expect(cubit.state.highlight?.exerciseId, 'bench');
      expect(cubit.state.exercise, bench);
      expect(cubit.state.choices, isEmpty);
      await cubit.close();
    },
  );

  test(
    'settings not loaded yet: automatic, the pick applies once loaded',
    () async {
      whenListen(
        settings,
        settingsStates.stream,
        initialState: settingsWith(null, loaded: false),
      );
      final cubit = build();
      await signIn(alice);
      await show({
        'squat': best(120, DateTime(2026, 11, 10)),
        'bench': best(90, DateTime(2026, 11, 1)),
      });
      expect(cubit.state.status, ProgressStrengthStatus.ready);
      expect(cubit.state.highlight?.exerciseId, 'bench');

      settingsStates.add(settingsWith('squat'));
      await pumpEventQueue();
      expect(cubit.state.highlight?.exerciseId, 'squat');
      await cubit.close();
    },
  );

  group('select', () {
    setUpAll(() => registerFallbackValue(UserSettings.defaultsFor(null)));

    test('saves a pick; Automatic clears even a stale one', () async {
      whenListen(
        settings,
        settingsStates.stream,
        initialState: settingsWith('gone'),
      );
      when(() => settings.update(any())).thenAnswer((_) async {});
      final cubit = build();
      await signIn(alice);
      await show({'bench': best(90, DateTime(2026, 11, 1))});
      // The stale pick is not among the choices, yet Automatic clears it.
      expect(cubit.state.picked, isNull);

      await cubit.select(null);
      await cubit.select('bench');
      final saved = verify(() => settings.update(captureAny())).captured;
      expect(
        [for (final s in saved.cast<UserSettings>()) s.strengthCardExerciseId],
        [null, 'bench'],
      );
      await cubit.close();
    });

    test('does nothing when it is the stored pick already', () async {
      final cubit = build();
      await cubit.select(null);
      verifyNever(() => settings.update(any()));
      await cubit.close();
    });
  });

  test('waits until every candidate is named', () async {
    whenListen(
      catalogue,
      catalogueStates.stream,
      initialState: CatalogueReady([squat], customLoaded: false),
    );
    final cubit = build();
    await signIn(alice);
    await show({
      'squat': best(120, DateTime(2026, 11, 10)),
      'custom_abc': best(70, DateTime(2026, 11, 12)),
    });
    expect(cubit.state.status, ProgressStrengthStatus.loading);

    catalogueStates.add(
      CatalogueReady([squat, move('custom_abc', name: 'Mine')]),
    );
    await pumpEventQueue();
    expect(cubit.state.status, ProgressStrengthStatus.ready);
    expect(cubit.state.choices, hasLength(2));
    await cubit.close();
  });

  test('a retired exercise drops from the choices', () async {
    final cubit = build();
    await signIn(alice);
    await show({
      'squat': best(120, DateTime(2026, 11, 10)),
      'retired': best(70, DateTime(2026, 11, 12)),
    });
    expect([for (final c in cubit.state.choices) c.exercise.id], ['squat']);
    expect(cubit.state.highlight?.exerciseId, 'squat');
    await cubit.close();
  });

  test('an exercise no longer in the library has no name', () async {
    final cubit = build();
    await signIn(alice);
    await show({'ex_retired': best(50, DateTime(2026, 11, 1))});

    expect(
      cubit.state,
      const ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: StrengthHighlight(
          exerciseId: 'ex_retired',
          e1rmKg: 50,
          trend: [50],
        ),
        trained: true,
      ),
    );
    await cubit.close();
  });

  test('trained without an e1RM: ready, empty, and says so', () async {
    final cubit = build();
    await signIn(alice);
    await show({
      'plank': ExerciseStats(
        history: [HistoryPoint(date: DateTime(2026, 11, 1), workoutId: 'w')],
      ),
    });
    expect(
      cubit.state,
      const ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        trained: true,
      ),
    );
    await cubit.close();
  });

  test('ready and empty before any workout', () async {
    final cubit = build();
    await signIn(alice);
    await show(const {});
    expect(
      cubit.state,
      const ProgressStrengthState(status: ProgressStrengthStatus.ready),
    );
    await cubit.close();
  });

  test('loading until custom exercises can be named', () async {
    whenListen(
      catalogue,
      catalogueStates.stream,
      initialState: CatalogueReady([squat], customLoaded: false),
    );
    final cubit = build();
    await signIn(alice);
    await show({'custom_abc': best(70, DateTime(2026, 11, 1))});
    expect(cubit.state.status, ProgressStrengthStatus.loading);

    catalogueStates.add(
      CatalogueReady([squat, move('custom_abc', name: 'Mine')]),
    );
    await pumpEventQueue();
    expect(cubit.state.status, ProgressStrengthStatus.ready);
    expect(cubit.state.exercise?.id, 'custom_abc');
    await cubit.close();
  });

  test('a failed stream is a failure until it delivers again', () async {
    final cubit = build();
    await signIn(alice);
    stats.addError(const NetworkFailure('offline'));
    await pumpEventQueue();
    expect(cubit.state.status, ProgressStrengthStatus.failure);

    cubit.retry();
    await show({'squat': best(120, DateTime(2026, 11, 1))});
    expect(cubit.state.status, ProgressStrengthStatus.ready);
    await cubit.close();
  });

  test('a failed catalogue is a failure, and retry reloads it', () async {
    when(() => catalogue.retry()).thenAnswer((_) async {});
    whenListen(
      catalogue,
      catalogueStates.stream,
      initialState: const CatalogueFailed(NetworkFailure('offline')),
    );
    final cubit = build();
    await signIn(alice);
    await show({'squat': best(120, DateTime(2026, 11, 1))});
    expect(cubit.state.status, ProgressStrengthStatus.failure);

    cubit.retry();
    verify(() => catalogue.retry()).called(1);
    await cubit.close();
  });

  test(
    'a user change starts over, never showing the previous user\'s',
    () async {
      final cubit = build();
      await signIn(alice);
      await show({'squat': best(120, DateTime(2026, 11, 1))});
      expect(cubit.state.status, ProgressStrengthStatus.ready);

      await signIn(bob);
      expect(cubit.state, const ProgressStrengthState());
      verify(() => repository.watchAllStats('u2')).called(1);
      await cubit.close();
    },
  );
}
