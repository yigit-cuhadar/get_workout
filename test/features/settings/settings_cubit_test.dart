import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show SetOptions;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/notifications/domain/reminder_settings_changes.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/settings/data/firestore_settings_repository.dart';
import 'package:get_workout/features/settings/domain/settings_repository.dart';
import 'package:get_workout/features/settings/domain/settings_usecases.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../../fake_time.dart';
import '../../user_document_snapshots.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// The stored settings, arriving only once [_arrive] completes.
class _LateSettings extends FirestoreSettingsRepository {
  _LateSettings(super.firestore, UserSettings defaults, this._arrive)
    : super(
        defaults: defaults,
        isGuest: (_) => false,
        deletionUnderway: DeletionUnderway(),
      );

  final Future<void> _arrive;

  @override
  Stream<UserSettings> watchSettings(String uid) async* {
    await _arrive;
    yield* super.watchSettings(uid);
  }
}

void main() {
  const defaults = UserSettings(
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
  );
  final pounds = defaults.copyWith(weightUnit: WeightUnit.lb);
  final dark = defaults.copyWith(themePreference: ThemePreference.dark);
  const guest = AuthUser(id: 'g1', isAnonymous: true);
  const member = AuthUser(id: 'u1', email: 'a@b.co');

  late MockAuthRepository auth;
  late MockSettingsRepository settings;
  late AuthUsers users;
  late Map<String, StreamController<UserSettings>> stored;

  setUpAll(() {
    registerFallbackValue(defaults);
    registerFallbackValue(Tip.autoWarmups);
  });

  setUp(() {
    auth = MockAuthRepository();
    settings = MockSettingsRepository();
    users = AuthUsers();
    stored = {};
    when(() => auth.watchUser()).thenAnswer((_) => users.stream);
    // Each subscription gets a fresh stream, as a re-listen does in
    // Firestore; [stored] holds the latest one per user.
    when(() => settings.watchSettings(any())).thenAnswer(
      (call) =>
          (stored[call.positionalArguments.first as String] =
                  StreamController<UserSettings>())
              .stream,
    );
  });

  const shortRetry = Duration(milliseconds: 10);

  SettingsCubit build([
    SettingsRepository? repository,
    Duration retryDelay = shortRetry,
  ]) => SettingsCubit(
    watchAuthUser: WatchAuthUser(auth),
    watchSettings: WatchSettings(repository ?? settings),
    updateSettings: UpdateSettings(repository ?? settings),
    markTipSeen: MarkTipSeen(repository ?? settings),
    defaults: defaults,
    retryDelay: retryDelay,
  );

  test('starts with the defaults', () {
    expect(build().state, const SettingsState(defaults));
  });

  blocTest<SettingsCubit, SettingsState>(
    'follows the settings of whoever is signed in',
    build: build,
    act: (_) async {
      users.add(guest);
      await pumpEventQueue();
      stored['g1']!.add(pounds);
      await pumpEventQueue();
      users.add(member);
      await pumpEventQueue();
      stored['u1']!.add(dark);
      await pumpEventQueue();
      // The previous user's stream is no longer followed.
      stored['g1']!.add(defaults);
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      const SettingsState(defaults),
      SettingsState(dark, loaded: true),
    ],
    verify: (_) => expect(stored['g1']!.hasListener, isFalse),
  );

  blocTest<SettingsCubit, SettingsState>(
    "after a user change, the previous user's settings are never used",
    setUp: () => when(
      () => settings.saveSettings(any(), any(), from: any(named: 'from')),
    ).thenAnswer((_) async => const Ok(null)),
    build: build,
    act: (cubit) async {
      users.add(guest);
      await pumpEventQueue();
      stored['g1']!.add(pounds);
      await pumpEventQueue();
      users.add(member);
      await pumpEventQueue();
      // The member's first snapshot has not arrived yet.
      expect(cubit.state, const SettingsState(defaults));
      await cubit.update(
        (s) => s.copyWith(themePreference: ThemePreference.dark),
      );
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      const SettingsState(defaults),
      SettingsState(dark),
    ],
    // Only the theme, whatever the member has stored.
    verify: (_) =>
        verify(() => settings.saveSettings('u1', dark, from: defaults))
            .called(1),
  );

  group('a change before the settings arrive', () {
    test('lands on top of what is stored', () async {
      final firestore = FakeFirebaseFirestore();
      final own = {'weightUnit': 'lb', 'language': 'de', 'stepGoal': 7000};
      await firestore.doc('users/u1').set({'settings': own});
      final arrives = Completer<void>();
      final cubit = build(_LateSettings(firestore, defaults, arrives.future));
      addTearDown(cubit.close);
      users.add(member);
      await pumpEventQueue();

      await cubit.update((_) => dark);
      expect(cubit.state, SettingsState(dark));
      arrives.complete();
      await pumpEventQueue();

      expect((await firestore.doc('users/u1').get()).data(), {
        'settings': {...own, 'themeMode': 'dark'},
      });
      expect(
        cubit.state,
        SettingsState(
          dark.copyWith(
            weightUnit: WeightUnit.lb,
            language: AppLanguage.german,
            stepGoal: 7000,
          ),
          loaded: true,
        ),
      );
    });

    blocTest<SettingsCubit, SettingsState>(
      'builds on the one before it',
      setUp: () => when(
        () => settings.saveSettings(any(), any(), from: any(named: 'from')),
      ).thenAnswer((_) async => const Ok(null)),
      build: build,
      act: (cubit) async {
        users.add(member);
        await pumpEventQueue();
        await cubit.update((_) => dark);
        await cubit.update((s) => s.copyWith(stepGoal: 7000));
      },
      expect: () => [
        SettingsState(dark),
        SettingsState(dark.copyWith(stepGoal: 7000)),
      ],
      verify: (_) => verify(
        () => settings.saveSettings(
          'u1',
          dark.copyWith(stepGoal: 7000),
          from: dark,
        ),
      ).called(1),
    );

    blocTest<SettingsCubit, SettingsState>(
      'that fails is taken back',
      setUp: () => when(
        () => settings.saveSettings(any(), any(), from: any(named: 'from')),
      ).thenAnswer((_) async => const Err(PermissionFailure())),
      build: build,
      act: (cubit) async {
        users.add(member);
        await pumpEventQueue();
        await cubit.update((_) => dark);
      },
      expect: () => [
        SettingsState(dark),
        const SettingsState(defaults, failure: PermissionFailure()),
      ],
    );

    for (final (list, change) in [
      (
        'plates',
        defaults.copyWith(customPlates: const [Plate(weightKg: 10, pairs: 1)]),
      ),
      (
        'measurements',
        defaults.copyWith(customTrackedMeasurements: {BodyMeasurement.waist}),
      ),
      ('warm-up sets', defaults.copyWith(warmups: defaults.warmups.toCustom())),
      (
        'start of the measurement reminder',
        defaults.withMeasurementReminder(
          enabled: true,
          today: CalendarDate(2026, 12, 22),
        ),
      ),
    ]) {
      blocTest<SettingsCubit, SettingsState>(
        'to the $list fails each time, as what is stored is not known',
        build: build,
        act: (cubit) async {
          users.add(member);
          await pumpEventQueue();
          await cubit.update((_) => change);
          await cubit.update((_) => change);
        },
        expect: () => [
          isA<SettingsState>()
              .having((s) => s.settings, 'settings', defaults)
              .having((s) => s.failure, 'failure', isA<NetworkFailure>()),
          const SettingsState(defaults),
          isA<SettingsState>().having(
            (s) => s.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ],
        verify: (_) => verifyNever(
          () => settings.saveSettings(any(), any(), from: any(named: 'from')),
        ),
      );
    }
  });

  test('a change applies to the settings as they are now', () async {
    final firestore = FakeFirebaseFirestore();
    await firestore.doc('users/u1').set({
      'settings': {'weightUnit': 'lb', 'stepGoal': 7000},
    });
    final cubit = build(
      FirestoreSettingsRepository(
        firestore,
        defaults: defaults,
        isGuest: (_) => false,
        deletionUnderway: DeletionUnderway(),
      ),
    );
    addTearDown(cubit.close);
    users.add(member);
    await pumpEventQueue();
    // Another device's change.
    await firestore.doc('users/u1').set({
      'settings': {'stepGoal': 8000},
    }, SetOptions(merge: true));
    await pumpEventQueue();
    await cubit.update((s) => s.copyWith(stepGoal: s.stepGoal + 1000));
    expect((await firestore.doc('users/u1').get()).data(), {
      'settings': {'weightUnit': 'lb', 'stepGoal': 9000},
    });
  });

  test('after a deletion the new guest has settings, no restart', () async {
    final snapshots = UserDocumentSnapshots();
    final deletionUnderway = DeletionUnderway();
    final cubit = build(
      FirestoreSettingsRepository(
        snapshots.firestore,
        defaults: defaults,
        isGuest: (uid) => uid == guest.id,
        deletionUnderway: deletionUnderway,
      ),
    );
    addTearDown(cubit.close);
    users.add(member);
    await pumpEventQueue();
    // Offline: the next try would come in the middle of the deletion.
    snapshots.add(null, cached: true);
    await pumpEventQueue();
    deletionUnderway.value = true;
    await Future<void>.delayed(shortRetry * 3);
    expect(snapshots.followed, isFalse);
    expect(snapshots.asked, 1);
    // The new guest may be there before the deletion is over.
    users
      ..add(null)
      ..add(guest);
    await pumpEventQueue();
    expect(snapshots.followed, isFalse);
    deletionUnderway.value = false;
    snapshots.add(null, cached: true);
    await pumpEventQueue();
    expect(cubit.state, const SettingsState(defaults, loaded: true));
    expect(snapshots.asked, 1);
  });

  test('keeping the units stores both, though they are the defaults', () async {
    final firestore = FakeFirebaseFirestore();
    final arrives = Completer<void>();
    final cubit = build(_LateSettings(firestore, defaults, arrives.future));
    addTearDown(cubit.close);
    users.add(member);
    await pumpEventQueue();
    // Nothing known yet: they may not be the user's.
    await cubit.keepUnits();
    expect((await firestore.doc('users/u1').get()).exists, isFalse);
    arrives.complete();
    await pumpEventQueue();
    await cubit.keepUnits();
    expect((await firestore.doc('users/u1').get()).data(), {
      'settings': {'weightUnit': 'kg', 'lengthUnit': 'cm'},
    });
  });

  test('the first read is over once they are loaded or cannot be', () async {
    final cubit = build();
    addTearDown(cubit.close);
    for (final (user, answer) in [
      (guest, () => stored['g1']!.add(pounds)),
      (member, () => stored['u1']!.addError(const NetworkFailure())),
    ]) {
      users.add(user);
      await pumpEventQueue();
      var over = false;
      unawaited(cubit.firstRead.then((_) => over = true));
      await pumpEventQueue();
      expect(over, isFalse);
      answer();
      await pumpEventQueue();
      expect(over, isTrue);
    }
  });

  for (final (what, act) in [
    ('a change', (SettingsCubit cubit) => cubit.update((_) => dark)),
    ('a tip seen', (SettingsCubit cubit) => cubit.tipSeen(Tip.setTypes)),
  ]) {
    test('$what while the stream is down follows it again at once', () async {
      when(() => settings.saveSettings(any(), any(), from: any(named: 'from')))
          .thenAnswer((_) async => const Ok(null));
      when(() => settings.markTipSeen(any(), any()))
          .thenAnswer((_) async => const Ok(null));
      final cubit = build(null, const Duration(hours: 1));
      addTearDown(cubit.close);
      users.add(member);
      await pumpEventQueue();
      stored['u1']!
        ..add(pounds)
        ..addError(const NetworkFailure());
      await pumpEventQueue();
      verify(() => settings.watchSettings('u1')).called(1);

      await act(cubit);
      verify(() => settings.watchSettings('u1')).called(1);
      stored['u1']!.add(dark);
      await pumpEventQueue();
      expect(cubit.state, SettingsState(dark, loaded: true));
    });
  }

  blocTest<SettingsCubit, SettingsState>(
    'signing out shows the defaults',
    build: build,
    act: (_) async {
      users.add(member);
      await pumpEventQueue();
      stored['u1']!.add(pounds);
      await pumpEventQueue();
      users.add(null);
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      const SettingsState(defaults),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'a profile change of the same user keeps the subscription',
    build: build,
    act: (_) async {
      users.add(member);
      await pumpEventQueue();
      users.add(const AuthUser(id: 'u1', email: 'a@b.co', displayName: 'A'));
    },
    verify: (_) => verify(() => settings.watchSettings('u1')).called(1),
  );

  blocTest<SettingsCubit, SettingsState>(
    'update saves for the current user',
    setUp: () => when(
      () => settings.saveSettings(any(), any(), from: any(named: 'from')),
    ).thenAnswer((_) async => const Ok(null)),
    build: build,
    act: (cubit) async {
      users.add(member);
      await pumpEventQueue();
      stored['u1']!.add(defaults);
      await pumpEventQueue();
      await cubit.update((_) => dark);
    },
    expect: () => [const SettingsState(defaults, loaded: true)],
    verify: (_) =>
        verify(() => settings.saveSettings('u1', dark, from: defaults))
            .called(1),
  );

  const failure = NetworkFailure();

  blocTest<SettingsCubit, SettingsState>(
    'a failed update keeps the previous settings and reports the failure',
    setUp: () => when(
      () => settings.saveSettings(any(), any(), from: any(named: 'from')),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    act: (cubit) async {
      users.add(member);
      await pumpEventQueue();
      stored['u1']!.add(pounds);
      await pumpEventQueue();
      await cubit.update((_) => dark);
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      SettingsState(pounds, failure: failure, loaded: true),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'the same failure again is reported again',
    setUp: () => when(
      () => settings.saveSettings(any(), any(), from: any(named: 'from')),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    act: (cubit) async {
      users.add(member);
      await pumpEventQueue();
      stored['u1']!.add(pounds);
      await pumpEventQueue();
      await cubit.update((_) => dark);
      await cubit.update((_) => dark);
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      SettingsState(pounds, failure: failure, loaded: true),
      SettingsState(pounds, loaded: true),
      SettingsState(pounds, failure: failure, loaded: true),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    "a previous user's failure is not reported",
    build: build,
    act: (cubit) async {
      final answer = Completer<Result<void>>();
      when(() => settings.saveSettings(any(), any(), from: any(named: 'from')))
          .thenAnswer((_) => answer.future);
      users.add(guest);
      await pumpEventQueue();
      stored['g1']!.add(pounds);
      await pumpEventQueue();
      final saving = cubit.update((_) => dark);
      users.add(member);
      await pumpEventQueue();
      answer.complete(const Err(failure));
      await saving;
    },
    expect: () => [
      SettingsState(pounds, loaded: true),
      const SettingsState(defaults),
    ],
  );

  test('a stream error keeps the settings and follows them again', () {
    final states = onFakeTime(build, (async, _) {
      users.add(member);
      async.flushMicrotasks();
      stored['u1']!
        ..add(pounds)
        ..addError(const PermissionFailure());
      async.elapse(shortRetry);
      stored['u1']!.add(dark);
    });
    expect(states, [
      SettingsState(pounds, loaded: true),
      SettingsState(dark, loaded: true),
    ]);
    verify(() => settings.watchSettings('u1')).called(2);
  });

  blocTest<SettingsCubit, SettingsState>(
    'update without a user saves nothing',
    build: build,
    act: (cubit) => cubit.update((_) => dark),
    expect: () => const <SettingsState>[],
    verify: (_) => verifyNever(
      () => settings.saveSettings(any(), any(), from: any(named: 'from')),
    ),
  );

  blocTest<SettingsCubit, SettingsState>(
    'a tip seen is marked once, never before the settings arrive',
    setUp: () =>
        when(() => settings.markTipSeen(any(), any()))
            .thenAnswer((_) async => const Ok(null)),
    build: build,
    act: (cubit) async {
      users.add(member);
      await pumpEventQueue();
      // Nothing known yet: no write over what is stored.
      await cubit.tipSeen(Tip.setTypes);
      stored['u1']!.add(defaults.copyWith(seenTips: {Tip.autoWarmups}));
      await pumpEventQueue();
      await cubit.tipSeen(Tip.autoWarmups);
      await cubit.tipSeen(Tip.setTypes);
    },
    expect: () => [
      SettingsState(
        defaults.copyWith(seenTips: {Tip.autoWarmups}),
        loaded: true,
      ),
    ],
    verify: (_) {
      verify(() => settings.markTipSeen('u1', Tip.setTypes)).called(1);
      verifyNever(() => settings.markTipSeen('u1', Tip.autoWarmups));
      verifyNever(
        () => settings.saveSettings(any(), any(), from: any(named: 'from')),
      );
    },
  );
}
