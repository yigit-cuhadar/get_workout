import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/core/user_document.dart';
import 'package:mocktail/mocktail.dart';

import '../user_document_snapshots.dart';

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  late UserDocumentSnapshots snapshots;
  late List<Object> events;
  late DeletionUnderway deletionUnderway;

  /// Follows the document of u1, values and errors into [events].
  void watch({bool guest = false, bool deleting = false}) {
    snapshots = UserDocumentSnapshots();
    events = [];
    deletionUnderway = DeletionUnderway()..value = deleting;
    final subscription = watchUserDocument(
      snapshots.firestore,
      'u1',
      isGuest: (_) => guest,
      deletionUnderway: deletionUnderway,
      logTag: 'test',
    ).listen(events.add, onError: events.add);
    addTearDown(subscription.cancel);
  }

  const settings = {
    'settings': {'themeMode': 'dark'},
  };
  const onboarded = {
    'profile': {'onboardingCompletedAt': null},
  };

  test('missing on the server is an empty document', () async {
    watch();
    snapshots.add(null);
    await pumpEventQueue();
    expect(events, [isEmpty]);
  });

  test('missing from the cache says nothing about an account', () async {
    watch();
    snapshots.add(null, cached: true);
    await pumpEventQueue();
    expect(events, [isA<NetworkFailure>()]);
  });

  test('nor do only the writes made here meanwhile', () async {
    watch();
    snapshots.add(settings, cached: true, pending: true);
    await pumpEventQueue();
    expect(events, [isA<NetworkFailure>()]);
  });

  test('a guest has only what this device knows', () async {
    watch(guest: true);
    snapshots
      ..add(null, cached: true)
      ..add(settings, cached: true, pending: true);
    await pumpEventQueue();
    expect(events, [isEmpty, settings]);
  });

  test('a cached document is read offline', () async {
    watch();
    snapshots.add(settings, cached: true);
    await pumpEventQueue();
    expect(events, [settings]);
  });

  test('a completed onboarding is known with writes pending', () async {
    watch();
    snapshots.add(onboarded, cached: true, pending: true);
    await pumpEventQueue();
    expect(events, [onboarded]);
  });

  test('a document once known stays so when the connection drops', () async {
    watch();
    snapshots
      ..add(null)
      ..add(settings, cached: true, pending: true);
    await pumpEventQueue();
    expect(events, [isEmpty, settings]);
  });

  group('a document missing here is asked of the server', () {
    test('which says it is missing: empty, with no error before', () async {
      watch();
      final answer = Completer<Map<String, dynamic>?>();
      snapshots
        ..server = (() => answer.future)
        ..add(null, cached: true)
        ..add(settings, cached: true, pending: true);
      await pumpEventQueue();
      expect(events, isEmpty);
      expect(snapshots.asked, 1);
      answer.complete(null);
      await pumpEventQueue();
      expect(events, [isEmpty]);
      // Known from here on, offline too.
      snapshots.add(settings, cached: true, pending: true);
      await pumpEventQueue();
      expect(events, [isEmpty, settings]);
    });

    test('which has it', () async {
      watch();
      snapshots
        ..server = (() async => settings)
        ..add(null, cached: true);
      await pumpEventQueue();
      expect(events, [settings]);
    });

    test('and its answer is not needed once the snapshot came', () async {
      watch();
      final answer = Completer<Map<String, dynamic>?>();
      snapshots
        ..server = (() => answer.future)
        ..add(null, cached: true)
        ..add(settings);
      await pumpEventQueue();
      answer.completeError(StateError('late'));
      await pumpEventQueue();
      expect(events, [settings]);
    });

    test('for 10 s at most', () {
      fakeAsync((async) {
        watch();
        snapshots
          ..server = (() => Completer<Map<String, dynamic>?>().future)
          ..add(null, cached: true);
        async.elapse(const Duration(milliseconds: 9900));
        expect(events, isEmpty);
        async.elapse(const Duration(milliseconds: 200));
        expect(events, [isA<NetworkFailure>()]);
      });
    });

    test('never for a guest', () async {
      watch(guest: true);
      snapshots.add(null, cached: true);
      await pumpEventQueue();
      expect(events, [isEmpty]);
      expect(snapshots.asked, 0);
    });
  });

  group('while the account is being deleted', () {
    test('it is not followed, and followed on when it was not', () async {
      watch();
      snapshots.add(settings);
      await pumpEventQueue();
      deletionUnderway.value = true;
      expect(snapshots.followed, isFalse);
      deletionUnderway.value = false;
      expect(snapshots.followed, isTrue);
      snapshots.add(onboarded);
      await pumpEventQueue();
      expect(events, [settings, onboarded]);
    });

    test('a follow that starts waits for the end', () async {
      watch(deleting: true);
      expect(snapshots.followed, isFalse);
      deletionUnderway.value = false;
      expect(snapshots.followed, isTrue);
    });

    for (final (name, answer) in [
      ('an answer', () async => null),
      ('no answer', () async => throw StateError('terminated')),
    ]) {
      test('$name of the server that arrives says nothing', () async {
        watch();
        final arrives = Completer<void>();
        snapshots
          ..server = (() => arrives.future.then((_) => answer()))
          ..add(null, cached: true);
        await pumpEventQueue();
        expect(snapshots.asked, 1);
        deletionUnderway.value = true;
        arrives.complete();
        await pumpEventQueue();
        expect(events, isEmpty);
        // Not deleted after all: asked again.
        deletionUnderway.value = false;
        snapshots
          ..server = (() async => settings)
          ..add(null, cached: true);
        await pumpEventQueue();
        expect(snapshots.asked, 2);
        expect(events, [settings]);
      });
    }
  });

  test('only the signed-in guest is a guest', () {
    final auth = _MockAuth();
    final currentUser = GetCurrentUser(auth);
    when(() => auth.currentUser)
        .thenReturn(const AuthUser(id: 'u1', isAnonymous: true));
    expect(isGuestUser(currentUser, 'u1'), isTrue);
    expect(isGuestUser(currentUser, 'u2'), isFalse);
    when(() => auth.currentUser)
        .thenReturn(const AuthUser(id: 'u1', email: 'a@b.co'));
    expect(isGuestUser(currentUser, 'u1'), isFalse);
    when(() => auth.currentUser).thenReturn(null);
    expect(isGuestUser(currentUser, 'u1'), isFalse);
  });
}
