import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_health/forge_health.dart';
import 'package:get_workout/features/calendar/domain/calendar_month.dart';
import 'package:get_workout/features/cardio/domain/cardio_repository.dart';
import 'package:get_workout/features/cardio/domain/cardio_session.dart';
import 'package:get_workout/features/cardio/domain/cardio_type.dart';
import 'package:get_workout/features/cardio/domain/cardio_usecases.dart';
import 'package:get_workout/features/cardio/domain/health_cardio.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/domain/program_repository.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/today/presentation/today_week_cubit.dart';
import 'package:get_workout/features/workout/domain/history_usecases.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../programs/fixtures.dart';
import '../workout/fixtures.dart' show workout;

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class MockCardioRepository extends Mock implements CardioRepository {}

class MockProgramRepository extends Mock implements ProgramRepository {}

class MockGetHealthCardio extends Mock implements GetHealthCardio {}

CalendarDate d(int year, int month, int day) => CalendarDate(year, month, day);

void main() {
  const alice = AuthUser(id: 'u1', isAnonymous: true);
  const bob = AuthUser(id: 'u2', isAnonymous: true);
  // Friday 13 November 2026; the Sunday week runs 8 to 14 November.
  var now = DateTime(2026, 11, 13, 12);
  final sunday = d(2026, 11, 8);
  final upperLower = program(id: 'p1');
  // Monday and Thursday. Monday's day 0 was done; Thursday's day 1 was
  // missed, so it comes again on Monday 16.
  final active = ActiveProgram(
    programId: 'p1',
    schedule: const {1: 0, 4: 1},
    nextDayIndex: 1,
    nextDate: d(2026, 11, 12),
    startedAt: DateTime(2026, 11, 2),
  );
  final upper = workout(
    'w1',
    const [],
    startedAt: DateTime(2026, 11, 9, 7),
    programId: 'p1',
    dayIndex: 0,
  );
  final run = CardioSession(
    id: 'c1',
    type: CardioType.treadmillRun,
    date: DateTime(2026, 11, 13, 7),
    duration: const Duration(minutes: 30),
  );
  // Wednesday's ride, in the health store only.
  final ride = HealthWorkout(
    id: 'h1',
    type: HealthWorkoutType.cycling,
    start: DateTime(2026, 11, 11, 7),
    duration: const Duration(minutes: 45),
    source: 'com.apple.health',
  );

  late AuthUsers users;
  late FakeHealthSteps health;

  /// The health reads asked of [holdHealth]'s use case, held until
  /// completed.
  late List<Completer<Result<List<CardioSession>>>> reads;
  late MockWorkoutRepository workouts;
  late MockCardioRepository cardio;
  late MockProgramRepository programs;

  /// The streams asked for, by user and first date.
  late Map<String, StreamController<List<Workout>>> workoutStreams;
  late Map<String, StreamController<List<CardioSession>>> cardioStreams;
  late Map<String, StreamController<List<Program>>> programStreams;
  late Map<String, StreamController<ActiveProgram?>> activeStreams;

  String key(Invocation call) =>
      '${call.positionalArguments.first} ${call.namedArguments[#from]}';

  setUpAll(() {
    registerFallbackValue(d(2026, 1, 1));
    registerFallbackValue((first: DateTime(2026), last: DateTime(2026)));
  });

  setUp(() {
    now = DateTime(2026, 11, 13, 12);
    users = AuthUsers();
    health = FakeHealthSteps(clock: () => now);
    reads = [];
    workouts = MockWorkoutRepository();
    cardio = MockCardioRepository();
    programs = MockProgramRepository();
    workoutStreams = {};
    cardioStreams = {};
    programStreams = {};
    activeStreams = {};
    when(
      () => workouts.watchWorkoutsBetween(
        any(),
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer(
      (call) => workoutStreams
          .putIfAbsent(key(call), StreamController<List<Workout>>.broadcast)
          .stream,
    );
    when(
      () => cardio.watchSessionsBetween(
        any(),
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer(
      (call) => cardioStreams
          .putIfAbsent(
            key(call),
            StreamController<List<CardioSession>>.broadcast,
          )
          .stream,
    );
    when(() => programs.watchPrograms(any())).thenAnswer(
      (call) => programStreams
          .putIfAbsent(
            call.positionalArguments.first as String,
            StreamController<List<Program>>.broadcast,
          )
          .stream,
    );
    when(() => programs.watchActiveProgram(any())).thenAnswer(
      (call) => activeStreams
          .putIfAbsent(
            call.positionalArguments.first as String,
            StreamController<ActiveProgram?>.broadcast,
          )
          .stream,
    );
  });

  tearDown(() => users.close());

  MockGetHealthCardio holdHealth() {
    final getHealth = MockGetHealthCardio();
    when(() => getHealth(any())).thenAnswer((_) {
      final read = Completer<Result<List<CardioSession>>>();
      reads.add(read);
      return read.future;
    });
    return getHealth;
  }

  TodayWeekCubit build({
    int firstWeekday = DateTime.sunday,
    GetHealthCardio? getHealth,
  }) {
    final auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    return TodayWeekCubit(
      firstWeekday: firstWeekday,
      watchAuthUser: WatchAuthUser(auth),
      watchWorkouts: WatchWorkoutsBetween(workouts),
      watchCardio: WatchCardioBetween(cardio),
      watchPrograms: WatchPrograms(programs),
      watchActiveProgram: WatchActiveProgram(programs),
      getHealth: getHealth ?? GetHealthCardio(health),
      clock: () => now,
    );
  }

  /// Signs [user] in and delivers their week.
  Future<void> load(
    AuthUser user, {
    CalendarDate? from,
    List<Workout> done = const [],
    List<CardioSession> sessions = const [],
    ActiveProgram? activeProgram,
  }) async {
    users.add(user);
    await pumpEventQueue();
    final week = '${user.id} ${from ?? sunday}';
    workoutStreams[week]!.add(done);
    cardioStreams[week]!.add(sessions);
    programStreams[user.id]!.add([upperLower]);
    activeStreams[user.id]!.add(activeProgram);
    await pumpEventQueue();
  }

  List<CalendarMark> marksOn(TodayWeekCubit cubit, CalendarDate date) =>
      calendarMarks(cubit.state.entriesOn(date));

  blocTest<TodayWeekCubit, TodayWeekState>(
    'knows the workouts finished today, oldest first',
    build: build,
    act: (_) {
      final morning = workout(
        'w2',
        const [],
        startedAt: DateTime(2026, 11, 13, 7),
      );
      final evening = workout(
        'w3',
        const [],
        startedAt: DateTime(2026, 11, 13, 18),
      );
      return load(alice, done: [upper, morning, evening], sessions: [run]);
    },
    verify: (cubit) => expect(
      cubit.state.doneToday?.map((workout) => workout.id),
      ['w2', 'w3'],
    ),
  );

  test('knows no workout today while loading, and none after a failure', () {
    final week = build().state;
    expect(week.doneToday, isNull);
    expect(
      TodayWeekState(
        today: week.today,
        days: week.days,
        status: TodayWeekStatus.failure,
      ).doneToday,
      isEmpty,
    );
  });

  test('starts loading on the locale\'s week, today included', () {
    final sundays = build().state;
    expect(sundays.status, TodayWeekStatus.loading);
    expect(sundays.today, d(2026, 11, 13));
    expect(sundays.days, [for (var i = 0; i < 7; i++) sunday.addDays(i)]);
    expect(
      build(firstWeekday: DateTime.monday).state.days.first,
      d(2026, 11, 9),
    );
  });

  blocTest<TodayWeekCubit, TodayWeekState>(
    'marks days done, planned and missed from the shared plan',
    build: build,
    act: (_) =>
        load(alice, done: [upper], sessions: [run], activeProgram: active),
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      verify(
        () => workouts.watchWorkoutsBetween(
          'u1',
          from: sunday,
          to: d(2026, 11, 14),
        ),
      ).called(1);
      // The program day done shows once, as its workout.
      expect(marksOn(cubit, d(2026, 11, 9)), [CalendarMark.workout]);
      expect(marksOn(cubit, d(2026, 11, 12)), [CalendarMark.missed]);
      expect(marksOn(cubit, d(2026, 11, 13)), [CalendarMark.cardio]);
      expect(marksOn(cubit, d(2026, 11, 8)), isEmpty);
      expect(marksOn(cubit, d(2026, 11, 14)), isEmpty);
    },
  );

  test('marks the health store\'s sessions as the calendar does', () async {
    health
      ..workoutsPermissionStatus = HealthPermission.granted
      ..workoutList = [ride];
    final cubit = build();
    await load(alice, sessions: [run]);
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(marksOn(cubit, d(2026, 11, 11)), [CalendarMark.cardio]);
    expect(
      cubit.state.entriesOn(d(2026, 11, 11)).single,
      isA<CardioEntry>().having((e) => e.session.id, 'id', 'health-h1'),
    );
    expect(marksOn(cubit, d(2026, 11, 13)), [CalendarMark.cardio]);
    await cubit.close();
  });

  test('reads only its own week from the health store', () async {
    final getHealth = holdHealth();
    final cubit = build(getHealth: getHealth);
    await load(alice);
    verify(
      () => getHealth((
        first: DateTime(2026, 11, 8),
        last: DateTime(2026, 11, 14),
      )),
    ).called(1);
    cubit.changeFirstWeekday(DateTime.monday);
    await pumpEventQueue();
    verify(
      () => getHealth((
        first: DateTime(2026, 11, 9),
        last: DateTime(2026, 11, 15),
      )),
    ).called(1);
    await cubit.close();
  });

  test('a failed health read leaves the week without them', () async {
    health
      ..workoutsPermissionStatus = HealthPermission.granted
      ..workoutList = [ride]
      ..failure = const UnknownFailure('store down');
    final cubit = build();
    await load(alice, sessions: [run]);
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(marksOn(cubit, d(2026, 11, 11)), isEmpty);
    expect(marksOn(cubit, d(2026, 11, 13)), [CalendarMark.cardio]);
    await cubit.close();
  });

  test('the week does not wait on the health store', () async {
    final cubit = build(getHealth: holdHealth());
    await load(alice, sessions: [run]);
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(marksOn(cubit, d(2026, 11, 11)), isEmpty);

    reads.single.complete(Ok([?healthSession(ride)]));
    await pumpEventQueue();
    expect(marksOn(cubit, d(2026, 11, 11)), [CalendarMark.cardio]);
    await cubit.close();
  });

  test('a health read landing after a failure leaves it failed', () async {
    final cubit = build(getHealth: holdHealth());
    await load(alice);
    expect(cubit.state.status, TodayWeekStatus.ready);

    workoutStreams['u1 $sunday']!.addError(const NetworkFailure('offline'));
    await pumpEventQueue();
    expect(cubit.state.status, TodayWeekStatus.failure);

    reads.single.complete(Ok([?healthSession(ride)]));
    await pumpEventQueue();
    expect(cubit.state.status, TodayWeekStatus.failure);
    expect(cubit.state.failure, const NetworkFailure('offline'));
    await cubit.close();
  });

  test('a health read landing after closing is dropped', () async {
    final cubit = build(getHealth: holdHealth());
    await load(alice);
    await cubit.close();
    reads.single.complete(Ok([?healthSession(ride)]));
    await pumpEventQueue();
    expect(marksOn(cubit, d(2026, 11, 11)), isEmpty);
  });

  test('reads the health store again when the app comes back', () async {
    health.workoutsPermissionStatus = HealthPermission.granted;
    final cubit = build();
    await load(alice);
    expect(marksOn(cubit, d(2026, 11, 11)), isEmpty);

    health.workoutList = [ride];
    cubit.refreshNow();
    await pumpEventQueue();
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(marksOn(cubit, d(2026, 11, 11)), [CalendarMark.cardio]);
    await cubit.close();
  });

  test('an older health read landing last is dropped', () async {
    final cubit = build(getHealth: holdHealth());
    await load(alice);
    // Two resumes in quick succession.
    cubit.refreshNow();
    expect(reads, hasLength(2));

    reads.last.complete(const Ok([]));
    await pumpEventQueue();
    reads.first.complete(Ok([?healthSession(ride)]));
    await pumpEventQueue();
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(marksOn(cubit, d(2026, 11, 11)), isEmpty);
    await cubit.close();
  });

  test('a user change drops the previous user\'s health read', () async {
    final cubit = build(getHealth: holdHealth());
    await load(alice);
    users.add(bob);
    await pumpEventQueue();
    await load(bob);
    expect(reads, hasLength(2));

    // Alice's read lands after Bob's week is ready.
    reads.first.complete(Ok([?healthSession(ride)]));
    await pumpEventQueue();
    expect(cubit.state.status, TodayWeekStatus.ready);
    expect(cubit.state.entries, isEmpty);
    await cubit.close();
  });

  blocTest<TodayWeekCubit, TodayWeekState>(
    'plans the next day on its date',
    build: () {
      // Wednesday, before Thursday's day.
      now = DateTime(2026, 11, 11, 12);
      return build();
    },
    act: (_) => load(alice, activeProgram: active),
    verify: (cubit) {
      expect(cubit.state.today, d(2026, 11, 11));
      expect(marksOn(cubit, d(2026, 11, 12)), [CalendarMark.planned]);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'without an active program only what was done shows',
    build: build,
    act: (_) => load(alice, done: [upper]),
    verify: (cubit) {
      expect(marksOn(cubit, d(2026, 11, 9)), [CalendarMark.workout]);
      expect(cubit.state.entries.values.expand(calendarMarks), [
        CalendarMark.workout,
      ]);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'programs that cannot be read still leave what was done',
    build: build,
    act: (_) async {
      users.add(alice);
      await pumpEventQueue();
      workoutStreams['u1 $sunday']!.add([upper]);
      cardioStreams['u1 $sunday']!.add(const []);
      programStreams['u1']!.addError(const NetworkFailure('offline'));
      activeStreams['u1']!.addError(const NetworkFailure('offline'));
      await pumpEventQueue();
    },
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      expect(marksOn(cubit, d(2026, 11, 9)), [CalendarMark.workout]);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'fails when the workouts cannot be read, and retries',
    build: build,
    act: (cubit) async {
      users.add(alice);
      await pumpEventQueue();
      workoutStreams['u1 $sunday']!.addError(const NetworkFailure('offline'));
      await pumpEventQueue();
      expect(cubit.state.status, TodayWeekStatus.failure);
      expect(cubit.state.failure, const NetworkFailure('offline'));
      cubit.retry();
      await pumpEventQueue();
      workoutStreams['u1 $sunday']!.add([upper]);
      cardioStreams['u1 $sunday']!.add(const []);
      programStreams['u1']!.add([upperLower]);
      activeStreams['u1']!.add(null);
      await pumpEventQueue();
    },
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      expect(marksOn(cubit, d(2026, 11, 9)), [CalendarMark.workout]);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'a user change drops the previous user\'s week',
    build: build,
    act: (cubit) async {
      await load(alice, done: [upper], activeProgram: active);
      users.add(bob);
      await pumpEventQueue();
      expect(cubit.state.status, TodayWeekStatus.loading);
      expect(cubit.state.entries, isEmpty);
      // Alice's streams no longer count.
      workoutStreams['u1 $sunday']!.add([upper]);
      await pumpEventQueue();
      expect(cubit.state.status, TodayWeekStatus.loading);
      await load(bob);
    },
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      expect(cubit.state.entries, isEmpty);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'a snapshot after the week ended follows the new week',
    build: build,
    act: (cubit) async {
      await load(alice, done: [upper]);
      // Saturday night turns into Sunday with the app in front.
      now = DateTime(2026, 11, 15, 0, 5);
      workoutStreams['u1 $sunday']!.add([upper]);
      await pumpEventQueue();
      expect(cubit.state.status, TodayWeekStatus.loading);
      expect(cubit.state.days.first, d(2026, 11, 15));
      await load(alice, from: d(2026, 11, 15));
    },
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      expect(cubit.state.today, d(2026, 11, 15));
      expect(cubit.state.days, [
        for (var i = 0; i < 7; i++) d(2026, 11, 15).addDays(i),
      ]);
      expect(cubit.state.entries, isEmpty);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'moves to the next week after midnight on its last day',
    build: build,
    act: (cubit) async {
      await load(alice, done: [upper]);
      now = DateTime(2026, 11, 14, 23);
      cubit.refreshNow();
      expect(cubit.state.today, d(2026, 11, 14));
      expect(cubit.state.days.first, sunday);
      now = DateTime(2026, 11, 15, 1);
      cubit.refreshNow();
      await pumpEventQueue();
      expect(cubit.state.status, TodayWeekStatus.loading);
      await load(alice, from: d(2026, 11, 15));
    },
    verify: (cubit) {
      expect(cubit.state.today, d(2026, 11, 15));
      expect(cubit.state.days.first, d(2026, 11, 15));
      expect(cubit.state.entries, isEmpty);
    },
  );

  blocTest<TodayWeekCubit, TodayWeekState>(
    'follows a new first weekday, the same one changes nothing',
    build: build,
    act: (cubit) async {
      await load(alice, done: [upper], activeProgram: active);
      final ready = cubit.state;
      cubit.changeFirstWeekday(DateTime.sunday);
      expect(cubit.state, ready);
      cubit.changeFirstWeekday(DateTime.monday);
      expect(cubit.state.status, TodayWeekStatus.loading);
      expect(cubit.firstWeekday, DateTime.monday);
      await load(alice, from: d(2026, 11, 9), done: [upper]);
    },
    verify: (cubit) {
      expect(cubit.state.status, TodayWeekStatus.ready);
      expect(cubit.state.days, [
        for (var i = 0; i < 7; i++) d(2026, 11, 9).addDays(i),
      ]);
      verify(
        () => workouts.watchWorkoutsBetween(
          'u1',
          from: d(2026, 11, 9),
          to: d(2026, 11, 15),
        ),
      ).called(1);
      expect(marksOn(cubit, d(2026, 11, 9)), [CalendarMark.workout]);
    },
  );
}
