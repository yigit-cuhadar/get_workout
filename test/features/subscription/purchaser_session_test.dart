import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/subscription/presentation/purchaser_session.dart';
import 'package:mocktail/mocktail.dart';

import '../../auth_users.dart';
import '../../fake_analytics.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockEntitlementCubit extends Mock implements EntitlementCubit {}

class MockRecordAdAttribution extends Mock implements RecordAdAttribution {}

void main() {
  const guest = AuthUser(id: 'g1', isAnonymous: true);
  const linked = AuthUser(id: 'g1', email: 'a@b.co');
  const other = AuthUser(id: 'u2', email: 'c@d.co');

  late AuthUsers users;
  late MockAuthRepository auth;
  late MockEntitlementCubit entitlement;
  late MockRecordAdAttribution recordAdAttribution;
  late PurchaserSession session;
  late Future<bool> Function(String uid) pastOnboarding;

  setUp(() {
    users = AuthUsers();
    auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => users.stream);
    entitlement = MockEntitlementCubit();
    when(() => entitlement.identify(any()))
        .thenAnswer((_) async => const Ok(null));
    when(entitlement.reset).thenAnswer((_) async => const Ok(null));
    pastOnboarding = (_) async => false;
    recordAdAttribution = MockRecordAdAttribution();
    when(() => recordAdAttribution(lookUp: any(named: 'lookUp')))
        .thenAnswer((_) async => const Ok(true));
  });

  // Called inside fakeAsync where timing matters, so its timers are fake.
  void start() => session = PurchaserSession(
    analytics: fakeAnalytics(),
    watchAuthUser: WatchAuthUser(auth),
    entitlement: entitlement,
    recordAdAttribution: recordAdAttribution,
    pastOnboarding: (uid) => pastOnboarding(uid),
    retryDelay: const Duration(seconds: 1),
    maxRetryDelay: const Duration(seconds: 2),
  );

  test('identifies the signed-in user and resets when signed out', () async {
    start();
    await pumpEventQueue();
    for (final user in [null, guest, other, null]) {
      users.add(user);
      await pumpEventQueue();
    }

    await session.cancel();
    verifyInOrder([
      entitlement.reset,
      () => entitlement.identify('g1'),
      () => entitlement.identify('u2'),
      entitlement.reset,
    ]);
  });

  test('records the ad attribution once per identified uid', () async {
    start();
    for (final user in [null, guest, linked, other, guest]) {
      users.add(user);
      await pumpEventQueue();
    }

    await session.cancel();
    // Once for g1 (linking and coming back do not repeat it), once for u2,
    // never while signed out.
    verify(() => recordAdAttribution(lookUp: any(named: 'lookUp'))).called(2);
  });

  test('records the ad attribution only after the switch succeeds', () {
    fakeAsync((async) {
      start();
      var attempts = 0;
      when(() => entitlement.identify('g1')).thenAnswer(
        (_) async =>
            ++attempts < 2 ? const Err(NetworkFailure()) : const Ok(null),
      );
      users.add(guest);
      async.flushMicrotasks();
      verifyNever(() => recordAdAttribution(lookUp: any(named: 'lookUp')));

      async.elapse(const Duration(seconds: 1));
      verify(() => recordAdAttribution(lookUp: any(named: 'lookUp'))).called(1);
      session.cancel();
    });
  });

  test('looks the attribution up only before onboarding is done', () async {
    pastOnboarding = (uid) async => uid == 'u2';
    start();
    users.add(guest);
    await pumpEventQueue();
    users.add(other);
    await pumpEventQueue();

    await session.cancel();
    verifyInOrder([
      () => recordAdAttribution(lookUp: true),
      () => recordAdAttribution(lookUp: false),
    ]);
  });

  test('a user switch while the profile loads drops the attribution', () async {
    final profile = Completer<bool>();
    pastOnboarding = (uid) => uid == 'g1' ? profile.future : Future.value(true);
    start();
    users.add(guest);
    await pumpEventQueue();
    users.add(other);
    await pumpEventQueue();
    profile.complete(false);
    await pumpEventQueue();

    await session.cancel();
    verify(() => recordAdAttribution(lookUp: false)).called(1);
    verifyNever(() => recordAdAttribution(lookUp: true));
  });

  test('a failed attribution is left at that', () async {
    when(() => recordAdAttribution(lookUp: any(named: 'lookUp')))
        .thenAnswer((_) async => const Err(NetworkFailure()));
    start();
    users.add(guest);
    await pumpEventQueue();

    await session.cancel();
    verify(() => recordAdAttribution(lookUp: any(named: 'lookUp'))).called(1);
  });

  test('linking keeps the uid, so the store user is not switched', () async {
    start();
    users
      ..add(guest)
      ..add(linked);
    await pumpEventQueue();

    await session.cancel();
    verify(() => entitlement.identify('g1')).called(1);
    verifyNever(entitlement.reset);
  });

  test('retries a failed switch with backoff until it succeeds', () {
    fakeAsync((async) {
      start();
      var attempts = 0;
      when(() => entitlement.identify('g1')).thenAnswer(
        (_) async =>
            ++attempts < 4 ? const Err(NetworkFailure()) : const Ok(null),
      );
      users.add(guest);
      async.flushMicrotasks();
      expect(attempts, 1);

      async.elapse(const Duration(seconds: 1));
      expect(attempts, 2);
      // Doubled, then capped at two seconds.
      async.elapse(const Duration(seconds: 2));
      expect(attempts, 3);
      async.elapse(const Duration(seconds: 2));
      expect(attempts, 4);

      async.elapse(const Duration(minutes: 1));
      expect(attempts, 4);
      session.cancel();
    });
  });

  test('resume retries a failed switch at once', () {
    fakeAsync((async) {
      start();
      var attempts = 0;
      when(() => entitlement.identify('g1')).thenAnswer(
        (_) async =>
            ++attempts < 2 ? const Err(NetworkFailure()) : const Ok(null),
      );
      users.add(guest);
      async.flushMicrotasks();

      session.resume();
      async.flushMicrotasks();
      expect(attempts, 2);

      session.resume();
      async.elapse(const Duration(seconds: 5));
      expect(attempts, 2);
      session.cancel();
    });
  });

  test('a new user drops the previous user\'s retry', () {
    fakeAsync((async) {
      start();
      when(() => entitlement.identify('g1'))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      users.add(guest);
      async.flushMicrotasks();

      users.add(other);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 10));

      verify(() => entitlement.identify('g1')).called(1);
      verify(() => entitlement.identify('u2')).called(1);
      session.cancel();
    });
  });

  group('crash reports', () {
    late List<Object> reported;

    setUp(() {
      reported = [];
      Log.onError = (error, _, _) => reported.add(error);
    });

    tearDown(() => Log.onError = null);

    void failRepeatedly(Failure failure) => fakeAsync((async) {
      start();
      when(() => entitlement.identify('g1'))
          .thenAnswer((_) async => Err(failure));
      users.add(guest);
      async.elapse(const Duration(seconds: 10));
      session.cancel();
    });

    test('being offline is not reported', () {
      failRepeatedly(const NetworkFailure());
      expect(reported, isEmpty);
    });

    test('an unexpected failure is reported once, not per retry', () {
      failRepeatedly(const UnknownFailure());
      expect(reported, hasLength(1));
    });
  });
}
