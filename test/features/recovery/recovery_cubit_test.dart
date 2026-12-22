import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/recovery/domain/recovery.dart';
import 'package:get_workout/features/recovery/domain/recovery_usecases.dart';
import 'package:get_workout/features/recovery/presentation/recovery_cubit.dart';
import 'package:get_workout/features/workout/domain/history_usecases.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class MockActiveWorkoutCubit extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

void main() {
  const alice = AuthUser(id: 'u1', email: 'a@b.co');
  const bob = AuthUser(id: 'u2', email: 'c@d.co');
  CalendarDate d(int y, int m, int day) => CalendarDate(y, m, day);

  // Wednesday 11 November 2026.
  var now = DateTime(2026, 11, 11, 12);

  Workout workoutOf(
    String id, {
    required int sets,
    DateTime? finishedAt,
    bool running = false,
    List<WorkoutSet>? extra,
  }) => Workout(
    id: id,
    startedAt: DateTime(2026, 11, 11, 10),
    finishedAt: running ? null : finishedAt ?? now,
    name: id,
    exercises: [
      WorkoutExercise(
        exerciseId: 'bench',
        name: 'Bench',
        loggingType: LoggingType.weightReps,
        mainMuscles: const [Muscle.pec],
        sets: [
          for (var i = 0; i < sets; i++)
            const WorkoutSet(weightKg: 60, reps: 8, done: true),
          ...?extra,
        ],
      ),
    ],
  );

  late MockAuthRepository auth;
  late MockWorkoutRepository workouts;
  late MockActiveWorkoutCubit active;
  late AuthUsers users;
  late StreamController<ActiveWorkoutState> actives;
  late Map<String, StreamController<List<Workout>>> ranges;

  setUpAll(() => registerFallbackValue(d(2026, 1, 1)));

  setUp(() {
    now = DateTime(2026, 11, 11, 12);
    auth = MockAuthRepository();
    workouts = MockWorkoutRepository();
    active = MockActiveWorkoutCubit();
    users = AuthUsers();
    actives = StreamController<ActiveWorkoutState>.broadcast();
    ranges = {};
    when(() => auth.watchUser()).thenAnswer((_) => users.stream);
    when(() => active.state)
        .thenReturn(const ActiveWorkoutState(status: WorkoutStatus.none));
    when(() => active.stream).thenAnswer((_) => actives.stream);
    when(
      () => workouts.watchWorkoutsBetween(
        any(),
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer((call) {
      final uid = call.positionalArguments.single;
      return ranges
          .putIfAbsent(
            '$uid ${call.namedArguments[#from]} ${call.namedArguments[#to]}',
            StreamController<List<Workout>>.broadcast,
          )
          .stream;
    });
  });

  RecoveryCubit build() => RecoveryCubit(
    watchAuthUser: WatchAuthUser(auth),
    watchWorkouts: WatchRecoveryWorkouts(
      WatchWorkoutsBetween(workouts),
      clock: () => now,
    ),
    getRecovery: const GetRecovery(),
    activeWorkout: active,
    clock: () => now,
  );

  StreamController<List<Workout>> window(String uid) =>
      ranges['$uid ${d(2026, 11, 8)} ${d(2026, 11, 12)}']!;

  Recovery recoveryOf(List<Workout> stored, [Workout? running]) =>
      const GetRecovery()(stored: stored, active: running, now: now);

  test('starts loading', () {
    expect(build().state, const RecoveryState());
  });

  blocTest<RecoveryCubit, RecoveryState>(
    'reads the workouts of the last three days up to the end of tomorrow',
    build: build,
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([workoutOf('a', sets: 2)]);
    },
    expect: () => [
      RecoveryState(
        status: RecoveryStatus.ready,
        recovery: recoveryOf([workoutOf('a', sets: 2)]),
      ),
    ],
    verify: (cubit) {
      expect(cubit.state.recovery!.of(Muscle.pec).fatigue, 2);
      verify(
        () => workouts.watchWorkoutsBetween(
          'u1',
          from: d(2026, 11, 8),
          to: d(2026, 11, 12),
        ),
      ).called(1);
    },
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'the workout in progress counts its done sets, also as they change',
    build: build,
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([workoutOf('a', sets: 1)]);
      await pumpEventQueue();
      actives.add(
        ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: workoutOf('run', sets: 2, running: true),
        ),
      );
      await pumpEventQueue();
      actives.add(
        ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: workoutOf(
            'run',
            sets: 2,
            running: true,
            extra: const [WorkoutSet(weightKg: 60, reps: 8)],
          ),
        ),
      );
      await pumpEventQueue();
      actives.add(
        ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: workoutOf('run', sets: 3, running: true),
        ),
      );
    },
    verify: (cubit) {
      expect(cubit.state.recovery!.of(Muscle.pec).fatigue, 4);
    },
    expect: () => [
      isA<RecoveryState>().having(
        (s) => s.recovery!.of(Muscle.pec).fatigue,
        'stored',
        1,
      ),
      isA<RecoveryState>().having(
        (s) => s.recovery!.of(Muscle.pec).fatigue,
        'with the running one',
        3,
      ),
      isA<RecoveryState>().having(
        (s) => s.recovery!.of(Muscle.pec).fatigue,
        'with another set done',
        4,
      ),
    ],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'one the server refused counts at the end it had, not as done now',
    build: () {
      when(() => active.state).thenReturn(
        ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: workoutOf('run', sets: 2, running: true),
          keptEnd: now.subtract(const Duration(days: 3)),
        ),
      );
      return build();
    },
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([]);
    },
    verify: (cubit) {
      expect(cubit.state.recovery!.of(Muscle.pec).fatigue, 0);
    },
    expect: () => [isA<RecoveryState>()],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'a stored copy of the workout in progress is not counted twice',
    build: () {
      when(() => active.state).thenReturn(
        ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: workoutOf('run', sets: 2, running: true),
        ),
      );
      return build();
    },
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([
        workoutOf('run', sets: 2, running: true),
        workoutOf('a', sets: 1),
      ]);
    },
    verify: (cubit) {
      expect(cubit.state.recovery!.of(Muscle.pec).fatigue, 3);
    },
    expect: () => [isA<RecoveryState>()],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'a failed read is a failure, retried on request',
    build: build,
    act: (cubit) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').addError(const NetworkFailure('x'));
      await pumpEventQueue();
      cubit.retry();
      window('u1').add(const []);
    },
    expect: () => [
      isA<RecoveryState>().having(
        (s) => s.status,
        'status',
        RecoveryStatus.failure,
      ),
      const RecoveryState(),
      isA<RecoveryState>().having(
        (s) => s.status,
        'status',
        RecoveryStatus.ready,
      ),
    ],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'a new user drops the recovery of the one before',
    build: build,
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([workoutOf('a', sets: 2)]);
      await pumpEventQueue();
      users.add(bob);
      await pumpEventQueue();
      users.add(null);
    },
    expect: () => [
      isA<RecoveryState>().having(
        (s) => s.status,
        'status',
        RecoveryStatus.ready,
      ),
      const RecoveryState(),
    ],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'refreshNow on the same day only recomputes with the new clock',
    build: build,
    act: (cubit) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([workoutOf('a', sets: 4)]);
      await pumpEventQueue();
      now = DateTime(2026, 11, 11, 20);
      cubit.refreshNow();
    },
    verify: (cubit) {
      // 8 h of 72 h gone: 4 * (1 - 8 / 72).
      expect(
        cubit.state.recovery!.of(Muscle.pec).fatigue,
        closeTo(4 * 64 / 72, 1e-9),
      );
      verify(
        () => workouts.watchWorkoutsBetween(
          any(),
          from: any(named: 'from'),
          to: any(named: 'to'),
        ),
      ).called(1);
    },
    expect: () => [isA<RecoveryState>(), isA<RecoveryState>()],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'refreshNow on a new day reads the window again, keeping what is shown',
    build: build,
    act: (cubit) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').add([workoutOf('a', sets: 4, finishedAt: now)]);
      await pumpEventQueue();
      now = DateTime(2026, 11, 12, 6);
      cubit.refreshNow();
      await pumpEventQueue();
      ranges['u1 ${d(2026, 11, 9)} ${d(2026, 11, 13)}']!.add([
        workoutOf('a', sets: 4, finishedAt: DateTime(2026, 11, 11, 12)),
      ]);
    },
    verify: (cubit) {
      // 18 h of 72 h gone: 4 * (1 - 18 / 72).
      expect(cubit.state.recovery!.of(Muscle.pec).fatigue, closeTo(3, 1e-9));
    },
    expect: () => [isA<RecoveryState>(), isA<RecoveryState>()],
  );

  blocTest<RecoveryCubit, RecoveryState>(
    'refreshNow after a failure reads again',
    build: build,
    act: (cubit) async {
      users.add(alice);
      await pumpEventQueue();
      window('u1').addError(const NetworkFailure('x'));
      await pumpEventQueue();
      cubit.refreshNow();
      window('u1').add(const []);
    },
    expect: () => [
      isA<RecoveryState>().having(
        (s) => s.status,
        'status',
        RecoveryStatus.failure,
      ),
      const RecoveryState(),
      isA<RecoveryState>().having(
        (s) => s.status,
        'status',
        RecoveryStatus.ready,
      ),
    ],
  );
}
