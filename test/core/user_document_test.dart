import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/core/user_document.dart';
import 'package:mocktail/mocktail.dart';

import '../user_document_snapshots.dart';

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  late UserDocumentSnapshots snapshots;
  late List<Object> events;

  /// Follows the document of u1, values and errors into [events].
  void watch({bool guest = false}) {
    snapshots = UserDocumentSnapshots();
    events = [];
    final subscription = watchUserDocument(
      snapshots.firestore,
      'u1',
      isGuest: (_) => guest,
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
