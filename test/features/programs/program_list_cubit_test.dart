import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/completed_days.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/domain/program_repository.dart';
import 'package:get_workout/features/programs/domain/program_schedule.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockProgramRepository extends Mock implements ProgramRepository {}

class MockCompletedDays extends Mock implements CompletedDays {}

void main() {
  const guest = AuthUser(id: 'g1', isAnonymous: true);
  const member = AuthUser(id: 'u1', email: 'a@b.co');
  // Wednesday 11 November 2026.
  var now = DateTime(2026, 11, 11, 12);
  final upperLower = program(id: 'p1');
  final other = program(id: 'p2', name: 'Arms');
  final active = ActiveProgram(
    programId: 'p1',
    schedule: const {1: 0, 4: 1},
    nextDayIndex: 1,
    nextDate: CalendarDate(2026, 11, 12),
    startedAt: DateTime(2026, 11, 2),
  );

  late MockAuthRepository auth;
  late MockProgramRepository repository;
  late MockCompletedDays completedDays;
  late StreamController<AuthUser?> users;
  late Map<String, StreamController<List<Program>>> programs;
  late Map<String, StreamController<ActiveProgram?>> actives;
  late StreamController<List<CompletedDay>> completed;
  late StreamController<Failure> rejected;
  late FakePremium premium;

  setUpAll(() {
    registerFallbackValue(CalendarDate(2026, 1, 1));
    registerFallbackValue(active);
  });

  setUp(() {
    auth = MockAuthRepository();
    repository = MockProgramRepository();
    completedDays = MockCompletedDays();
    users = StreamController<AuthUser?>();
    programs = {};
    actives = {};
    completed = StreamController<List<CompletedDay>>.broadcast();
    rejected = StreamController<Failure>.broadcast();
    premium = FakePremium();
    now = DateTime(2026, 11, 11, 12);
    when(() => auth.watchUser()).thenAnswer((_) => users.stream);
    when(() => repository.rejectedWrites).thenAnswer((_) => rejected.stream);
    when(() => repository.updateActiveProgram(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.watchPrograms(any())).thenAnswer(
      (call) => programs
          .putIfAbsent(
            call.positionalArguments.first as String,
            StreamController<List<Program>>.new,
          )
          .stream,
    );
    when(() => repository.watchActiveProgram(any())).thenAnswer(
      (call) => actives
          .putIfAbsent(
            call.positionalArguments.first as String,
            StreamController<ActiveProgram?>.new,
          )
          .stream,
    );
    when(
      () => completedDays.watch(
        any(),
        any(),
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer((_) => completed.stream);
  });

  ProgramListCubit build() => ProgramListCubit(
    firstWeekday: DateTime.monday,
    watchAuthUser: WatchAuthUser(auth),
    watchPrograms: WatchPrograms(repository),
    watchActiveProgram: WatchActiveProgram(repository),
    watchCompletedDays: WatchCompletedDays(completedDays),
    watchRejectedWrites: WatchRejectedProgramWrites(repository),
    resolveMissedDay: ResolveMissedDay(repository, clock: () => now),
    moveNextDay: MoveNextDay(repository, clock: () => now),
    watchPremium: WatchPremium(premium),
    clock: () => now,
  );

  Future<void> signIn(AuthUser user) async {
    users.add(user);
    await pumpEventQueue();
  }

  test('starts loading', () {
    expect(build().state, const ProgramListState());
  });

  blocTest<ProgramListCubit, ProgramListState>(
    'is ready once programs and the active program are known',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([other, upperLower]);
      await pumpEventQueue();
      actives['u1']!.add(null);
    },
    expect: () => [
      ProgramListState(
        status: ProgramListStatus.ready,
        today: CalendarDate(2026, 11, 11),
        programs: [other, upperLower],
      ),
    ],
    verify: (cubit) {
      expect(cubit.state.activeProgram, isNull);
      expect(cubit.state.otherPrograms, [other, upperLower]);
      verifyNever(
        () => completedDays.watch(
          any(),
          any(),
          from: any(named: 'from'),
          to: any(named: 'to'),
        ),
      );
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'plans the active program\'s week with its done days',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([other, upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      completed.add([
        CompletedDay(date: CalendarDate(2026, 11, 9), dayIndex: 0),
      ]);
    },
    skip: 1,
    expect: () => [
      ProgramListState(
        status: ProgramListStatus.ready,
        today: CalendarDate(2026, 11, 11),
        programs: [other, upperLower],
        active: active,
        week: 2,
        nextDate: CalendarDate(2026, 11, 12),
        weekPlan: [
          PlannedDay(
            date: CalendarDate(2026, 11, 9),
            dayIndex: 0,
            status: PlannedStatus.done,
          ),
          PlannedDay(
            date: CalendarDate(2026, 11, 12),
            dayIndex: 1,
            status: PlannedStatus.planned,
          ),
        ],
      ),
    ],
    verify: (cubit) {
      expect(cubit.state.activeProgram, upperLower);
      expect(cubit.state.otherPrograms, [other]);
      verify(
        () => completedDays.watch(
          'u1',
          'p1',
          from: CalendarDate(2026, 11, 9),
          to: CalendarDate(2026, 11, 15),
        ),
      ).called(1);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a finished program is marked and plans nothing',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([program(id: 'p1', lengthWeeks: 1)]);
      actives['u1']!.add(active);
    },
    verify: (cubit) {
      expect(cubit.state.finished, isTrue);
      expect(cubit.state.weekPlan, isEmpty);
      expect(cubit.state.nextDate, isNull);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'an active program that no longer exists shows as none',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([other]);
      actives['u1']!.add(active);
    },
    verify: (cubit) {
      expect(cubit.state.status, ProgramListStatus.ready);
      expect(cubit.state.activeProgram, isNull);
      expect(cubit.state.weekPlan, isEmpty);
      expect(cubit.state.otherPrograms, [other]);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a user change resets to loading and follows the new user',
    build: build,
    act: (_) async {
      await signIn(guest);
      programs['g1']!.add([other]);
      actives['g1']!.add(null);
      await pumpEventQueue();
      await signIn(member);
      programs['g1']!.add([upperLower]);
      await pumpEventQueue();
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(null);
    },
    expect: () => [
      ProgramListState(
        status: ProgramListStatus.ready,
        today: CalendarDate(2026, 11, 11),
        programs: [other],
      ),
      const ProgramListState(),
      ProgramListState(
        status: ProgramListStatus.ready,
        today: CalendarDate(2026, 11, 11),
        programs: [upperLower],
      ),
    ],
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'signing out leaves it loading with nothing shown',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([other]);
      actives['u1']!.add(null);
      await pumpEventQueue();
      await signIn(const AuthUser(id: 'g2', isAnonymous: true));
    },
    skip: 1,
    expect: () => [const ProgramListState()],
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a failing stream shows a failure until retried',
    build: build,
    act: (cubit) async {
      await signIn(member);
      programs['u1']!.addError(const PermissionFailure());
      await pumpEventQueue();
      programs.clear();
      actives.clear();
      cubit.retry();
      await pumpEventQueue();
      programs['u1']!.add([other]);
      actives['u1']!.add(null);
    },
    expect: () => [
      const ProgramListState(
        status: ProgramListStatus.failure,
        failure: PermissionFailure(),
      ),
      const ProgramListState(),
      ProgramListState(
        status: ProgramListStatus.ready,
        today: CalendarDate(2026, 11, 11),
        programs: [other],
      ),
    ],
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'reports a rejected write once',
    build: build,
    act: (cubit) async {
      rejected.add(const PermissionFailure());
      await pumpEventQueue();
      // Shown by the one notice in the shell; a second clear changes
      // nothing.
      cubit
        ..rejectionShown()
        ..rejectionShown();
    },
    expect: () => [
      const ProgramListState(writeRejected: true),
      const ProgramListState(),
    ],
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'refreshing on a new day replans, a new week follows its done days',
    build: build,
    act: (cubit) async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      // Friday: Thursday's day was missed.
      now = DateTime(2026, 11, 13, 8);
      cubit.refreshNow();
      // Monday of the next week.
      now = DateTime(2026, 11, 16, 8);
      cubit.refreshNow();
    },
    skip: 1,
    expect: () => [
      isA<ProgramListState>().having((s) => s.weekPlan, 'weekPlan', [
        PlannedDay(
          date: CalendarDate(2026, 11, 12),
          dayIndex: 1,
          status: PlannedStatus.missed,
        ),
      ]),
      // Still missed: the missed day comes first again, on Monday in place
      // of Monday's own day.
      isA<ProgramListState>().having((s) => s.weekPlan, 'weekPlan', [
        PlannedDay(
          date: CalendarDate(2026, 11, 16),
          dayIndex: 1,
          status: PlannedStatus.planned,
        ),
        // Thursday does its own day again.
        PlannedDay(
          date: CalendarDate(2026, 11, 19),
          dayIndex: 1,
          status: PlannedStatus.planned,
        ),
      ]),
    ],
    verify: (_) => verify(
      () => completedDays.watch(
        'u1',
        'p1',
        from: CalendarDate(2026, 11, 16),
        to: CalendarDate(2026, 11, 22),
      ),
    ).called(1),
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a new first weekday after a failure keeps the failure',
    build: build,
    act: (cubit) async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      programs['u1']!.addError(const PermissionFailure());
      await pumpEventQueue();
      cubit.changeFirstWeekday(DateTime.sunday);
      await pumpEventQueue();
    },
    skip: 2,
    expect: () => <ProgramListState>[],
    verify: (cubit) {
      expect(cubit.state.status, ProgramListStatus.failure);
      expect(cubit.firstWeekday, DateTime.sunday);
      // Only the done days of the first load were asked for.
      verify(
        () => completedDays.watch(
          any(),
          any(),
          from: any(named: 'from'),
          to: any(named: 'to'),
        ),
      ).called(1);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a new first weekday keeps the done days until the new week\'s arrive',
    build: build,
    act: (cubit) async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      final monday = CompletedDay(date: CalendarDate(2026, 11, 9), dayIndex: 0);
      completed.add([monday]);
      await pumpEventQueue();
      cubit.changeFirstWeekday(DateTime.sunday);
      await pumpEventQueue();
      // Anything replanning before they arrive keeps the known ones.
      programs['u1']!.add([upperLower]);
      await pumpEventQueue();
      completed.add([monday]);
    },
    skip: 2,
    // The Sunday week's plan is the Monday week's here: nothing changes on
    // screen, not even for a moment without the done Monday.
    expect: () => <ProgramListState>[],
    verify: (cubit) {
      expect(cubit.state.weekPlan.first.status, PlannedStatus.done);
      verify(
        () => completedDays.watch(
          'u1',
          'p1',
          from: CalendarDate(2026, 11, 8),
          to: CalendarDate(2026, 11, 14),
        ),
      ).called(1);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'plans the week from a new first weekday with its done days',
    build: build,
    act: (cubit) async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      // Sunday 15 November: the last day of a Monday week.
      now = DateTime(2026, 11, 15, 8);
      cubit.refreshNow();
      cubit.changeFirstWeekday(DateTime.sunday);
      await pumpEventQueue();
      completed.add(const []);
    },
    verify: (cubit) {
      // The Sunday week starts today; the missed Thursday shows no more.
      expect(cubit.state.weekPlan, [
        PlannedDay(
          date: CalendarDate(2026, 11, 16),
          dayIndex: 1,
          status: PlannedStatus.planned,
        ),
        // Thursday does its own day again.
        PlannedDay(
          date: CalendarDate(2026, 11, 19),
          dayIndex: 1,
          status: PlannedStatus.planned,
        ),
      ]);
      verify(
        () => completedDays.watch(
          'u1',
          'p1',
          from: CalendarDate(2026, 11, 15),
          to: CalendarDate(2026, 11, 21),
        ),
      ).called(1);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'counts a finished program\'s workouts over its whole run',
    build: build,
    act: (cubit) async {
      await signIn(member);
      // One week from Monday 2 November: over since Monday 9.
      programs['u1']!.add([program(id: 'p1', lengthWeeks: 1)]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      expect(cubit.state.finished, isTrue);
      expect(cubit.state.workoutCount, isNull);
      expect(cubit.state.nextDayIndex, isNull);
      completed.add([
        CompletedDay(date: CalendarDate(2026, 11, 2), dayIndex: 0),
        CompletedDay(date: CalendarDate(2026, 11, 5), dayIndex: 1),
      ]);
      await pumpEventQueue();
    },
    verify: (cubit) {
      expect(cubit.state.workoutCount, 2);
      verify(
        () => completedDays.watch(
          'u1',
          'p1',
          from: CalendarDate(2026, 11, 2),
          to: CalendarDate(2026, 11, 11),
        ),
      ).called(1);
    },
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a running program has no workout count and starts its next day',
    build: build,
    act: (_) async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
      completed.add([
        CompletedDay(date: CalendarDate(2026, 11, 9), dayIndex: 0),
      ]);
      await pumpEventQueue();
    },
    verify: (cubit) {
      expect(cubit.state.workoutCount, isNull);
      expect(cubit.state.nextDayIndex, 1);
      expect(cubit.state.today, CalendarDate(2026, 11, 11));
    },
  );

  group('a missed day', () {
    // Thursday's day 1 was missed; today is Friday 13 November.
    setUp(() => now = DateTime(2026, 11, 13, 8));

    Future<void> ready() async {
      await signIn(member);
      programs['u1']!.add([upperLower]);
      actives['u1']!.add(active);
      await pumpEventQueue();
    }

    blocTest<ProgramListCubit, ProgramListState>(
      'is offered with the date it would move to',
      build: build,
      act: (_) => ready(),
      verify: (cubit) {
        expect(
          cubit.state.missed,
          PlannedDay(
            date: CalendarDate(2026, 11, 12),
            dayIndex: 1,
            status: PlannedStatus.missed,
          ),
        );
        expect(cubit.state.moveDate, CalendarDate(2026, 11, 16));
        // Until resolved it comes first again, on the next training day.
        expect(cubit.state.nextDate, CalendarDate(2026, 11, 16));
        // Today asks about it before the next day starts.
        expect(cubit.state.nextDayIndex, 1);
        expect(cubit.state.missed, isNotNull);
      },
    );

    blocTest<ProgramListCubit, ProgramListState>(
      'is not offered when it was done on its date',
      build: build,
      act: (_) async {
        await ready();
        completed.add([
          CompletedDay(date: CalendarDate(2026, 11, 12), dayIndex: 1),
        ]);
        await pumpEventQueue();
      },
      verify: (cubit) {
        expect(cubit.state.missed, isNull);
        expect(cubit.state.moveDate, isNull);
        expect(
          cubit.state.weekPlan.where((d) => d.status == PlannedStatus.missed),
          isEmpty,
        );
      },
    );

    blocTest<ProgramListCubit, ProgramListState>(
      'is not offered while nothing was missed',
      build: () {
        now = DateTime(2026, 11, 12, 8);
        return build();
      },
      act: (_) => ready(),
      verify: (cubit) {
        expect(cubit.state.missed, isNull);
        expect(cubit.state.moveDate, isNull);
      },
    );

    for (final (choice, expected) in [
      (
        MissedDayChoice.doToday,
        active.copyWith(nextDate: CalendarDate(2026, 11, 13)),
      ),
      (
        MissedDayChoice.moveToNextWeekday,
        active.copyWith(nextDate: CalendarDate(2026, 11, 16)),
      ),
      (
        MissedDayChoice.skip,
        active.copyWith(nextDayIndex: 0, nextDate: CalendarDate(2026, 11, 16)),
      ),
    ]) {
      blocTest<ProgramListCubit, ProgramListState>(
        'resolves it: ${choice.name}',
        build: build,
        act: (cubit) async {
          await ready();
          await cubit.resolveMissed(choice);
        },
        verify: (cubit) {
          verify(() => repository.updateActiveProgram('u1', expected))
              .called(1);
          expect(cubit.state.resolving, isFalse);
          expect(cubit.state.resolveFailure, isNull);
        },
      );
    }

    blocTest<ProgramListCubit, ProgramListState>(
      'a choice the server refuses later is reported as a refused write',
      build: build,
      act: (cubit) async {
        await ready();
        await cubit.resolveMissed(MissedDayChoice.doToday);
        // The write looked done offline; the server refuses it later.
        rejected.add(const PermissionFailure());
        await pumpEventQueue();
        expect(cubit.state.writeRejected, isTrue);
        expect(cubit.state.resolveFailure, isNull);
        cubit.rejectionShown();
      },
      verify: (cubit) => expect(cubit.state.writeRejected, isFalse),
    );

    blocTest<ProgramListCubit, ProgramListState>(
      'a failed resolution is reported once',
      setUp: () =>
          when(() => repository.updateActiveProgram(any(), any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      act: (cubit) async {
        await ready();
        final resolving = cubit.resolveMissed(MissedDayChoice.skip);
        expect(cubit.state.resolving, isTrue);
        await resolving;
        expect(cubit.state.resolveFailure, const NetworkFailure());
        cubit.resolveFailureShown();
      },
      verify: (cubit) {
        expect(cubit.state.resolving, isFalse);
        expect(cubit.state.resolveFailure, isNull);
      },
    );

    group('requireProgramSlot', () {
      final three = [
        program(id: 'p1'),
        program(id: 'p2', name: 'B'),
        program(id: 'p3', name: 'C'),
      ];

      Future<(bool, int)> ask(bool? hasPremium, List<Program> mine) async {
        final cubit = build();
        addTearDown(cubit.close);
        await signIn(member);
        premium.controller.add(hasPremium);
        programs['u1']!.add(mine);
        actives['u1']!.add(null);
        await pumpEventQueue();
        var paywalls = 0;
        final allowed = await cubit.requireProgramSlot(() async {
          paywalls++;
          return false;
        });
        return (allowed, paywalls);
      }

      test('opens the paywall for a free user at the limit', () async {
        expect(await ask(false, three), (false, 1));
      });

      test('lets a free user under the limit add', () async {
        expect(await ask(false, three.take(2).toList()), (true, 0));
      });

      test('never limits Premium', () async {
        expect(await ask(true, three), (true, 0));
      });

      test('never limits while the status is unknown', () async {
        expect(await ask(null, three), (true, 0));
      });
    });

    group('of a premium copy', () {
      setUp(
        () => when(
          () => repository.watchPrograms('u1'),
        ).thenAnswer((_) => Stream.value([program(id: 'p1', premium: true)])),
      );

      Future<void> readyWith(bool? hasPremium) async {
        await signIn(member);
        premium.controller.add(hasPremium);
        actives['u1']!.add(active);
        await pumpEventQueue();
      }

      blocTest<ProgramListCubit, ProgramListState>(
        'is locked without premium, still active and not resolved',
        build: build,
        act: (cubit) async {
          await readyWith(false);
          await cubit.resolveMissed(MissedDayChoice.skip);
        },
        verify: (cubit) {
          expect(cubit.state.active, active);
          expect(
            cubit.state.access(cubit.state.activeProgram!),
            ProgramAccess.locked,
          );
          verifyNever(() => repository.updateActiveProgram(any(), any()));
        },
      );

      blocTest<ProgramListCubit, ProgramListState>(
        'waits while premium is unknown',
        build: build,
        act: (cubit) async {
          await readyWith(null);
          await cubit.resolveMissed(MissedDayChoice.skip);
        },
        verify: (cubit) {
          expect(
            cubit.state.access(cubit.state.activeProgram!),
            ProgramAccess.waiting,
          );
          verifyNever(() => repository.updateActiveProgram(any(), any()));
        },
      );

      blocTest<ProgramListCubit, ProgramListState>(
        'opens again with premium',
        build: build,
        act: (cubit) async {
          await readyWith(false);
          premium.controller.add(true);
          await pumpEventQueue();
          await cubit.resolveMissed(MissedDayChoice.skip);
        },
        verify: (cubit) {
          expect(
            cubit.state.access(cubit.state.activeProgram!),
            ProgramAccess.open,
          );
          verify(() => repository.updateActiveProgram('u1', any())).called(1);
        },
      );
    });
  });

  blocTest<ProgramListCubit, ProgramListState>(
    'a user change clears the previous user\'s notices',
    build: build,
    act: (_) async {
      await signIn(member);
      rejected.add(const PermissionFailure());
      await pumpEventQueue();
      await signIn(guest);
    },
    verify: (cubit) => expect(cubit.state, const ProgramListState()),
  );

  blocTest<ProgramListCubit, ProgramListState>(
    'a user change clears the previous user\'s premium',
    build: build,
    act: (_) async {
      await signIn(member);
      premium.controller.add(true);
      await pumpEventQueue();
      await signIn(guest);
    },
    verify: (cubit) => expect(cubit.state.premium, isNull),
  );

  test('nextDayIndex is the active program\'s next day while it runs', () {
    ProgramListState ready({List<Program>? programs, bool finished = false}) =>
        ProgramListState(
          status: ProgramListStatus.ready,
          programs: programs ?? [upperLower],
          active: active,
          finished: finished,
        );
    expect(ready().nextDayIndex, 1);
    expect(
      ready(
        programs: [
          upperLower.copyWith(days: [upperLower.days.first]),
        ],
      ).nextDayIndex,
      0,
    );
    expect(ready(finished: true).nextDayIndex, isNull);
    expect(ready(programs: [other]).nextDayIndex, isNull);
  });

  test('runProgress counts past weeks in full and this one by its days', () {
    PlannedDay day(int d, PlannedStatus status) => PlannedDay(
      date: CalendarDate(2026, 11, d),
      dayIndex: 0,
      status: status,
    );
    ProgramListState state({int? lengthWeeks, bool finished = false}) =>
        ProgramListState(
          status: ProgramListStatus.ready,
          programs: [program(id: 'p1', lengthWeeks: lengthWeeks)],
          active: active,
          week: 2,
          finished: finished,
          weekPlan: [
            day(9, PlannedStatus.done),
            day(11, PlannedStatus.planned),
            day(13, PlannedStatus.missed),
          ],
        );

    expect(state(lengthWeeks: 4).weekDaysDone, 1);
    expect(state(lengthWeeks: 4).runProgress, closeTo((1 + 1 / 3) / 4, 1e-9));
    expect(state().runProgress, isNull);
    expect(state(lengthWeeks: 4, finished: true).runProgress, isNull);
    expect(
      const ProgramListState(
        week: 1,
        status: ProgramListStatus.ready,
      ).runProgress,
      isNull,
    );
  });
}
