import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_notifications/forge_notifications.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/body/domain/body_repository.dart';
import 'package:get_workout/features/body/domain/body_usecases.dart';
import 'package:get_workout/features/notifications/domain/notification_repository.dart';
import 'package:get_workout/features/notifications/domain/notifications_usecases.dart';
import 'package:get_workout/features/notifications/domain/reminder_settings_changes.dart';
import 'package:get_workout/features/notifications/domain/reminder_plan.dart';
import 'package:get_workout/features/notifications/presentation/notifications_cubit.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/premium_status.dart';
import 'package:get_workout/features/programs/domain/program_usecases.dart';
import 'package:get_workout/features/programs/domain/program_schedule.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/settings/domain/settings_repository.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../../fake_analytics.dart';
import '../../loaded_settings.dart';
import '../programs/fixtures.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockProgramListCubit extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class MockNotificationRepository extends Mock
    implements NotificationRepository, NotificationAccessRepository {}

class MockFollowAnnouncements extends Mock implements FollowAnnouncements {}

class MockBodyRepository extends Mock implements BodyRepository {}

class _Premium implements PremiumStatus {
  _Premium(this._stream);
  final Stream<bool?> _stream;

  @override
  Stream<bool?> watch() => _stream;
}

const AnnouncementAudience _en = (language: 'en', premium: null);

void main() {
  // Wednesday 11 November 2026, 07:00.
  final now = DateTime(2026, 11, 11, 7);
  final today = CalendarDate(2026, 11, 11);
  const base = UserSettings(
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
  );
  final reminding = base.copyWith(
    workoutReminder: const WorkoutReminderSettings(enabled: true),
    measurementReminder: MeasurementReminderSettings(
      enabled: true,
      from: today,
    ),
  );
  final active = ActiveProgram(
    programId: 'p1',
    schedule: const {1: 0, 3: 1, 5: 2},
    nextDayIndex: 0,
    nextDate: today,
    startedAt: DateTime(2026, 11, 2),
  );

  ProgramListState ready({bool premiumCopy = false, bool? premium = false}) =>
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: [program(id: 'p1', premium: premiumCopy)],
        active: active,
        premium: premium,
      );

  late MockAuthRepository auth;
  late AuthUsers users;
  late Map<String, StreamController<UserSettings>> settings;
  late MockProgramListCubit programs;
  late StreamController<ProgramListState> programStates;
  late MockNotificationRepository device;
  late MockFollowAnnouncements announcements;
  late StreamController<bool?> premium;
  late bool allowed;
  late bool asked;
  late bool requestGrants;
  late RecordingTelemetry telemetry;

  /// What each sync asked for, in order.
  late List<({ReminderKind kind, List<ReminderNotice> wanted})> syncs;

  /// Each user's body entries: what is known at once (none: still loading)
  /// and later changes.
  late Map<String, List<BodyEntry>?> knownEntries;
  late Map<String, StreamController<List<BodyEntry>>> entryChanges;

  /// While set, every sync waits for it.
  Completer<void>? gate;

  setUpAll(() {
    registerFallbackValue(ReminderKind.workout);
    registerFallbackValue(base);
    registerFallbackValue(_en);
  });

  setUp(() {
    users = AuthUsers();
    settings = {};
    auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    programs = MockProgramListCubit();
    programStates = StreamController.broadcast(sync: true);
    when(() => programs.state).thenReturn(const ProgramListState());
    when(() => programs.stream).thenAnswer((_) => programStates.stream);
    device = MockNotificationRepository();
    announcements = MockFollowAnnouncements();
    premium = StreamController.broadcast(sync: true);
    allowed = true;
    asked = true;
    requestGrants = true;
    telemetry = RecordingTelemetry();
    syncs = [];
    knownEntries = {};
    entryChanges = {};
    gate = null;
    when(device.allowed).thenAnswer((_) async => Ok(allowed));
    when(device.askedHere).thenAnswer((_) async => Ok(asked));
    when(device.request).thenAnswer((_) async {
      asked = true;
      allowed = requestGrants;
      return Ok(allowed);
    });
    when(device.openSettings).thenAnswer((_) async => const Ok(null));
    when(device.refreshTimeZone).thenAnswer((_) async => const Ok(null));
    when(() => device.syncReminders(any(), any())).thenAnswer((call) async {
      syncs.add((
        kind: call.positionalArguments[0] as ReminderKind,
        wanted: call.positionalArguments[1] as List<ReminderNotice>,
      ));
      await gate?.future;
      return const Ok(null);
    });
    when(() => announcements(any())).thenAnswer((_) async => const Ok(true));
  });

  tearDown(() async {
    await users.close();
    await programStates.close();
    await premium.close();
    for (final controller in [...settings.values, ...entryChanges.values]) {
      await controller.close();
    }
  });

  late SettingsCubit settingsCubit;

  NotificationsCubit build({DateTime? at}) {
    final repository = MockSettingsRepository();
    when(() => repository.saveSettings(any(), any(), from: any(named: 'from')))
        .thenAnswer((_) async => const Ok(null));
    when(() => repository.watchSettings(any())).thenAnswer(
      (call) => settings
          .putIfAbsent(
            call.positionalArguments.single as String,
            () => StreamController.broadcast(sync: true),
          )
          .stream,
    );
    final body = MockBodyRepository();
    when(() => body.watchEntries(any())).thenAnswer((call) async* {
      final uid = call.positionalArguments.single as String;
      final changes = entryChanges.putIfAbsent(
        uid,
        () => StreamController.broadcast(sync: true),
      );
      // Nobody has entries unless a test says otherwise.
      final known = knownEntries.containsKey(uid)
          ? knownEntries[uid]
          : const <BodyEntry>[];
      if (known != null) yield known;
      yield* changes.stream;
    });
    return NotificationsCubit(
      watchAuthUser: WatchAuthUser(auth),
      settings: settingsCubit = settingsOver(repository, auth),
      watchMeasured: WatchMeasuredDates(body),
      programs: programs,
      watchPremium: WatchPremium(_Premium(premium.stream)),
      planWorkout: const PlanWorkoutReminders(),
      planMeasurement: const PlanMeasurementReminders(),
      sync: SyncReminders(device),
      getAccess: GetNotificationAccess(device),
      requestAccess: AskNotificationAccess(
        RequestNotificationAccess(device),
        fakeAnalytics(telemetry),
      ),
      getAsked: GetNotificationsAsked(device),
      openSettings: OpenNotificationSettings(device),
      refreshTimeZone: RefreshTimeZone(device),
      followAnnouncements: announcements,
      workoutText: (reminder, language) => (
        title: language == AppLanguage.turkish ? 'Antrenman' : 'Workout',
        body: reminder.day == null
            ? reminder.programName
            : '${reminder.day!.day.name} · ${reminder.programName}',
      ),
      measurementText: (language) => (
        title: language == AppLanguage.turkish ? 'Ölçüm' : 'Measure',
        body: 'Log it',
      ),
      language: (language) => language.code ?? 'en',
      clock: () => at ?? now,
    );
  }

  /// Signs in [uid] and lets the cubit follow them.
  Future<void> signIn(String uid) async {
    users.add(AuthUser(id: uid));
    await pumpEventQueue();
  }

  void emitSettings(String uid, UserSettings value) =>
      settings[uid]!.add(value);

  void emitPrograms(ProgramListState state) {
    when(() => programs.state).thenReturn(state);
    programStates.add(state);
  }

  List<ReminderNotice> lastOf(ReminderKind kind) =>
      syncs.lastWhere((sync) => sync.kind == kind).wanted;

  test(
    'plans both kinds once the user\'s settings and programs are known',
    () async {
      final cubit = build();
      await signIn('u1');
      emitPrograms(ready());
      await pumpEventQueue();
      expect(syncs, isEmpty, reason: 'settings still loading');

      emitSettings('u1', reminding);
      await pumpEventQueue();

      final workout = lastOf(ReminderKind.workout);
      expect(workout.first.at, DateTime(2026, 11, 11, 8));
      expect(workout.first.body, 'Upper · Upper Lower');
      expect(workout[1].body, 'Upper Lower');
      expect(lastOf(ReminderKind.measurement), hasLength(4));
      expect(lastOf(ReminderKind.measurement).first.title, 'Measure');
      await cubit.close();
    },
  );

  test('before the settings are loaded only a reminder turned on meanwhile is '
      'planned', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    await settingsCubit.update((s) => s.copyWith(stepGoal: 7000));
    await pumpEventQueue();
    expect(syncs, isEmpty, reason: 'stored reminders are not known yet');

    await settingsCubit.update((s) => s.withWorkoutReminder(enabled: true));
    await pumpEventQueue();
    expect(syncs.map((sync) => sync.kind), [ReminderKind.workout]);
    expect(lastOf(ReminderKind.workout), isNotEmpty);
    await cubit.close();
  });

  group('measurement days', () {
    BodyEntry measuredOn(DateTime date) => BodyEntry(
      id: '$date',
      date: date,
      measurements: const {BodyMeasurement.waist: 80},
    );

    test('a reminder is skipped on a day already measured', () async {
      knownEntries['u1'] = [
        measuredOn(DateTime(2026, 11, 11, 6)),
        // A quick weight log is no measurement day.
        BodyEntry(id: 'w', date: DateTime(2026, 12, 9, 6), weightKg: 80),
      ];
      final cubit = build();
      await signIn('u1');
      emitSettings('u1', reminding);
      await pumpEventQueue();

      final dates = [
        for (final reminder in lastOf(ReminderKind.measurement))
          CalendarDate.of(reminder.at),
      ];
      expect(dates.first, CalendarDate(2026, 12, 9));
      expect(dates, isNot(contains(today)));
      await cubit.close();
    });

    test('reminders are planned again when the entries change', () async {
      final cubit = build();
      await signIn('u1');
      emitSettings('u1', reminding);
      await pumpEventQueue();
      expect(CalendarDate.of(lastOf(ReminderKind.measurement).first.at), today);

      entryChanges['u1']!.add([measuredOn(DateTime(2026, 11, 11, 6, 30))]);
      await pumpEventQueue();

      expect(
        CalendarDate.of(lastOf(ReminderKind.measurement).first.at),
        CalendarDate(2026, 12, 9),
      );
      await cubit.close();
    });

    test(
      'measurement reminders wait for the entries; turned off clears',
      () async {
        knownEntries['u1'] = null;
        final cubit = build();
        await signIn('u1');
        emitSettings('u1', reminding);
        await pumpEventQueue();
        expect(
          syncs.where((sync) => sync.kind == ReminderKind.measurement),
          isEmpty,
        );

        emitSettings('u1', base);
        await pumpEventQueue();
        expect(lastOf(ReminderKind.measurement), isEmpty);
        await cubit.close();
      },
    );
  });

  test('leaves workout reminders alone while programs load', () async {
    final cubit = build();
    await signIn('u1');
    await pumpEventQueue();
    emitSettings('u1', reminding);
    await pumpEventQueue();

    expect(syncs.map((sync) => sync.kind), [ReminderKind.measurement]);
    await cubit.close();
  });

  test('a premium copy waits for the premium status, then is locked', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready(premiumCopy: true, premium: null));
    emitSettings('u1', reminding);
    await pumpEventQueue();
    expect(syncs.where((sync) => sync.kind == ReminderKind.workout), isEmpty);

    emitPrograms(ready(premiumCopy: true));
    await pumpEventQueue();

    expect(lastOf(ReminderKind.workout), isEmpty);
    await cubit.close();
  });

  test('a schedule or settings change plans again', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    emitSettings('u1', reminding);
    await pumpEventQueue();

    // Today's day done: the program moved on to Friday.
    emitPrograms(
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: [program(id: 'p1')],
        active: active.copyWith(
          nextDayIndex: 1,
          nextDate: CalendarDate(2026, 11, 13),
        ),
        weekPlan: [
          PlannedDay(date: today, dayIndex: 0, status: PlannedStatus.done),
        ],
        premium: false,
      ),
    );
    await pumpEventQueue();
    expect(lastOf(ReminderKind.workout).first.at, DateTime(2026, 11, 13, 8));
    expect(lastOf(ReminderKind.workout).first.body, 'Lower · Upper Lower');

    emitSettings(
      'u1',
      reminding.copyWith(workoutReminder: const WorkoutReminderSettings()),
    );
    await pumpEventQueue();
    expect(lastOf(ReminderKind.workout), isEmpty);
    await cubit.close();
  });

  test(
    'a change of user drops the previous user\'s reminders at once',
    () async {
      final cubit = build();
      await signIn('u1');
      emitPrograms(ready());
      emitSettings('u1', reminding);
      await pumpEventQueue();
      syncs.clear();

      await signIn('u2');
      await pumpEventQueue();

      expect(syncs, [
        (kind: ReminderKind.workout, wanted: const <ReminderNotice>[]),
        (kind: ReminderKind.measurement, wanted: const <ReminderNotice>[]),
      ]);
      await cubit.close();
    },
  );

  test('signing out drops the reminders', () async {
    final cubit = build();
    users.add(null);
    await pumpEventQueue();

    expect(syncs.map((sync) => sync.wanted), everyElement(isEmpty));
    expect(syncs, hasLength(2));
    await cubit.close();
  });

  test('the first user at start keeps the reminders until planned', () async {
    final cubit = build();
    await signIn('u1');
    await pumpEventQueue();

    expect(syncs, isEmpty);
    await cubit.close();
  });

  test('resuming refreshes the time zone and plans again', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    emitSettings('u1', reminding);
    await pumpEventQueue();
    syncs.clear();

    await cubit.resumed();
    await pumpEventQueue();

    verify(device.refreshTimeZone).called(1);
    expect(syncs.map((sync) => sync.kind), [
      ReminderKind.workout,
      ReminderKind.measurement,
    ]);
    await cubit.close();
  });

  group('a reminder turned off is cleared whatever the programs say', () {
    final off = reminding.copyWith(
      workoutReminder: const WorkoutReminderSettings(minute: 1200),
    );
    for (final (name, programState) in [
      ('loading', const ProgramListState()),
      (
        'failed',
        const ProgramListState(
          status: ProgramListStatus.failure,
          failure: UnknownFailure('offline'),
        ),
      ),
      ('premium unknown', ready(premiumCopy: true, premium: null)),
    ]) {
      test(name, () async {
        final cubit = build();
        await signIn('u1');
        emitPrograms(programState);
        emitSettings('u1', off);
        await pumpEventQueue();

        expect(lastOf(ReminderKind.workout), isEmpty);
        await cubit.close();
      });
    }
  });

  test(
    'a time changed while programs load applies once they are known',
    () async {
      final cubit = build();
      await signIn('u1');
      emitSettings(
        'u1',
        reminding.copyWith(
          workoutReminder: const WorkoutReminderSettings(
            enabled: true,
            minute: 1200,
          ),
        ),
      );
      await pumpEventQueue();
      expect(syncs.where((sync) => sync.kind == ReminderKind.workout), isEmpty);

      emitPrograms(ready());
      await pumpEventQueue();

      expect(lastOf(ReminderKind.workout).first.at, DateTime(2026, 11, 11, 20));
      await cubit.close();
    },
  );

  test(
    'changes during a running sync are planned once, on the latest',
    () async {
      final cubit = build();
      await signIn('u1');
      emitPrograms(ready());
      gate = Completer();
      emitSettings('u1', reminding);
      await pumpEventQueue();
      expect(syncs, hasLength(1), reason: 'the first sync is running');

      for (final minute in [600, 660]) {
        emitSettings(
          'u1',
          reminding.copyWith(
            workoutReminder: WorkoutReminderSettings(
              enabled: true,
              minute: minute,
            ),
          ),
        );
      }
      gate!.complete();
      gate = null;
      await pumpEventQueue();

      final workout = syncs.where((sync) => sync.kind == ReminderKind.workout);
      expect(workout, hasLength(2));
      expect(workout.last.wanted.first.at, DateTime(2026, 11, 11, 11));
      await cubit.close();
    },
  );

  test(
    'a user change during a running sync ends with nothing pending',
    () async {
      final cubit = build();
      await signIn('u1');
      emitPrograms(ready());
      gate = Completer();
      emitSettings('u1', reminding);
      await pumpEventQueue();

      await signIn('u2');
      emitPrograms(const ProgramListState());
      gate!.complete();
      gate = null;
      await pumpEventQueue();

      expect(lastOf(ReminderKind.workout), isEmpty);
      expect(lastOf(ReminderKind.measurement), isEmpty);
      await cubit.close();
    },
  );

  test('switching to another program reminds of that one', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    emitSettings('u1', reminding);
    await pumpEventQueue();

    emitPrograms(
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: [
          program(id: 'p1'),
          program(id: 'p2', name: 'Push Pull'),
        ],
        active: ActiveProgram(
          programId: 'p2',
          schedule: const {4: 0},
          nextDayIndex: 0,
          nextDate: CalendarDate(2026, 11, 12),
          startedAt: now,
        ),
        premium: false,
      ),
    );
    await pumpEventQueue();

    final workout = lastOf(ReminderKind.workout);
    expect(workout.first.at, DateTime(2026, 11, 12, 8));
    expect(workout.first.body, 'Upper · Push Pull');
    expect(workout[1].body, 'Push Pull');
    await cubit.close();
  });

  test('deleting the active program drops its reminders', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    emitSettings('u1', reminding);
    await pumpEventQueue();

    emitPrograms(
      ProgramListState(
        status: ProgramListStatus.ready,
        active: active,
        premium: false,
      ),
    );
    await pumpEventQueue();

    expect(lastOf(ReminderKind.workout), isEmpty);
    await cubit.close();
  });

  test('writes reminders in the language of the user\'s settings', () async {
    final cubit = build();
    await signIn('u1');
    emitPrograms(ready());
    emitSettings('u1', reminding);
    await pumpEventQueue();
    expect(lastOf(ReminderKind.measurement).first.title, 'Measure');

    emitSettings('u1', reminding.copyWith(language: AppLanguage.turkish));
    await pumpEventQueue();
    expect(lastOf(ReminderKind.workout).first.title, 'Antrenman');
    expect(lastOf(ReminderKind.measurement).first.title, 'Ölçüm');
    await cubit.close();
  });

  group('access', () {
    test('known at start; announcements followed once allowed', () async {
      final cubit = build();
      await pumpEventQueue();

      expect(
        cubit.state,
        const NotificationAccessState(allowed: true, asked: true),
      );
      verify(() => announcements(_en)).called(1);

      await cubit.resumed();
      verifyNever(() => announcements(any()));
      await cubit.close();
    });

    test('not allowed: no announcements until the user allows', () async {
      allowed = false;
      final cubit = build();
      await pumpEventQueue();
      expect(
        cubit.state,
        const NotificationAccessState(allowed: false, asked: true),
      );
      verifyNever(() => announcements(any()));

      expect(await cubit.allow(), isTrue);

      expect(
        cubit.state,
        const NotificationAccessState(allowed: true, asked: true),
      );
      await pumpEventQueue();
      verify(() => announcements(_en)).called(1);
      expect(telemetry.logged, [
        [
          'permission_result',
          {'permission': 'notifications', 'result': 'allowed'},
        ],
      ]);
      await cubit.close();
    });

    test('allowing does not wait for announcements to be followed', () async {
      allowed = false;
      final following = Completer<Result<bool>>();
      when(() => announcements(any())).thenAnswer((_) => following.future);
      final cubit = build();
      await pumpEventQueue();

      expect(await cubit.allow(), isTrue);

      await pumpEventQueue();
      verify(() => announcements(_en)).called(1);
      following.complete(const Ok(true));
      await cubit.close();
    });

    test('a refusal is reported', () async {
      allowed = false;
      requestGrants = false;
      final cubit = build();
      await pumpEventQueue();

      expect(await cubit.allow(), isFalse);
      expect(
        cubit.state,
        const NotificationAccessState(allowed: false, asked: true),
      );
      expect(telemetry.logged, [
        [
          'permission_result',
          {'permission': 'notifications', 'result': 'refused'},
        ],
      ]);
      await cubit.close();
    });

    test('a request that fails is no refusal but an unknown answer', () async {
      allowed = false;
      final cubit = build();
      await pumpEventQueue();
      when(device.request)
          .thenAnswer((_) async => const Err(UnknownFailure('platform')));

      expect(await cubit.allow(), isFalse);
      expect(telemetry.logged, [
        [
          'permission_result',
          {'permission': 'notifications', 'result': 'unknown'},
        ],
      ]);
      await cubit.close();
    });

    test('a device never asked reads as not asked until it is', () async {
      allowed = false;
      asked = false;
      final cubit = build();
      await pumpEventQueue();
      expect(
        cubit.state,
        const NotificationAccessState(allowed: false, asked: false),
      );

      requestGrants = false;
      expect(await cubit.allow(), isFalse);
      expect(
        cubit.state,
        const NotificationAccessState(allowed: false, asked: true),
      );
      await cubit.close();
    });

    test('allowed already: nothing is asked', () async {
      final cubit = build();
      await pumpEventQueue();

      expect(await cubit.allow(), isTrue);
      verifyNever(device.request);
      expect(telemetry.logged, isEmpty);
      await cubit.close();
    });

    test('a failed follow is tried again on resume', () async {
      when(() => announcements(any()))
          .thenAnswer((_) async => const Err(UnknownFailure('offline')));
      final cubit = build();
      await pumpEventQueue();

      await cubit.resumed();

      verify(() => announcements(_en)).called(2);
      await cubit.close();
    });

    test('a follow without an APNs token is tried again on resume', () async {
      when(() => announcements(any())).thenAnswer((_) async => const Ok(false));
      final cubit = build();
      await pumpEventQueue();

      await cubit.resumed();

      verify(() => announcements(_en)).called(2);
      await cubit.close();
    });

    test('a follow that took is not repeated on resume', () async {
      final cubit = build();
      await pumpEventQueue();

      await cubit.resumed();

      verify(() => announcements(_en)).called(1);
      await cubit.close();
    });

    test('follows the Premium state as it becomes known and changes', () async {
      final cubit = build();
      await pumpEventQueue();
      verify(() => announcements(_en)).called(1);

      premium.add(false);
      await pumpEventQueue();
      premium
        ..add(false)
        ..add(true);
      await pumpEventQueue();

      verifyInOrder([
        () => announcements((language: 'en', premium: false)),
        () => announcements((language: 'en', premium: true)),
      ]);
      verifyNoMoreInteractions(announcements);
      await cubit.close();
    });

    test(
      'a Premium change follows nothing until notifications are allowed',
      () async {
        allowed = false;
        final cubit = build();
        await pumpEventQueue();

        premium.add(true);
        await pumpEventQueue();
        verifyNever(() => announcements(any()));

        await cubit.allow();
        await pumpEventQueue();
        verify(() => announcements((language: 'en', premium: true))).called(1);
        await cubit.close();
      },
    );

    test('follows the language of the signed-in user\'s settings, once they '
        'arrive, and its changes', () async {
      final cubit = build();
      await pumpEventQueue();
      verify(() => announcements(_en)).called(1);

      await signIn('u1');
      await pumpEventQueue();
      verifyNever(() => announcements(any()));

      emitSettings('u1', reminding.copyWith(language: AppLanguage.turkish));
      await pumpEventQueue();
      verify(() => announcements((language: 'tr', premium: null))).called(1);

      emitSettings(
        'u1',
        reminding.copyWith(language: AppLanguage.turkish, stepGoal: 9000),
      );
      await pumpEventQueue();
      verifyNever(() => announcements(any()));

      emitSettings('u1', reminding);
      await pumpEventQueue();
      verify(() => announcements(_en)).called(1);
      await cubit.close();
    });

    test('topic changes of two Premium states never overlap', () async {
      final first = Completer<Result<bool>>();
      var calls = 0;
      when(() => announcements(any())).thenAnswer((_) {
        calls++;
        return calls == 1 ? first.future : Future.value(const Ok(true));
      });
      final cubit = build();
      await pumpEventQueue();

      premium.add(true);
      await pumpEventQueue();
      expect(calls, 1, reason: 'waits for the first follow');

      first.complete(const Ok(true));
      await pumpEventQueue();
      expect(calls, 2);
      await cubit.close();
    });
  });
}
