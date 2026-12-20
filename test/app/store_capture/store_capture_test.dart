import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:get_workout/app/store_capture/capture_handshake.dart';
import 'package:get_workout/app/store_capture/store_capture.dart';
import 'package:mocktail/mocktail.dart';

class _MockScreens extends Mock implements CaptureScreens {}

class _MockHandshake extends Mock implements CaptureHandshake {}

void main() {
  group('guestUid', () {
    test('a guest is the user the host seeds', () {
      expect(guestUid(const AuthUser(id: 'g1', isAnonymous: true)), 'g1');
    });

    test('an account is refused, named by its address', () {
      expect(
        () => guestUid(const AuthUser(id: 'u1', email: 'dev@example.com')),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('dev@example.com'),
          ),
        ),
      );
    });
  });

  group('parseShots', () {
    test('all is every shot, the lock screen last', () {
      expect(parseShots('all'), Shot.values);
      expect(Shot.values.last, Shot.lock);
    });

    test('names by file, in shot order, each once', () {
      expect(parseShots(' lock,today , plan,today'), [
        Shot.plan,
        Shot.today,
        Shot.lock,
      ]);
      expect(parseShots('exercise_bench,calendar'), [
        Shot.calendar,
        Shot.exerciseBench,
      ]);
    });

    test('an unknown name is refused', () {
      expect(() => parseShots('today,logger'), throwsFormatException);
      expect(() => parseShots(''), throwsFormatException);
    });

    test('file names are the captures the compositor reads', () {
      expect(Shot.values.map((shot) => shot.file), [
        'plan',
        'today',
        'progress',
        'calendar',
        'volume',
        'strength',
        'exercise_bench',
        'lock',
      ]);
    });
  });

  test('the calendar shows last month in the first half of a month', () {
    expect(calendarShowsLastMonth(DateTime(2027, 1, 3)), isTrue);
    expect(calendarShowsLastMonth(DateTime(2027, 1, 14)), isTrue);
    expect(calendarShowsLastMonth(DateTime(2027, 1, 15)), isFalse);
    expect(calendarShowsLastMonth(DateTime(2026, 12, 31)), isFalse);
  });

  group('runCapture', () {
    late _MockScreens screens;
    late _MockHandshake host;
    late List<Duration> waits;

    Future<void> run(String request) => runCapture(
      request,
      screens,
      host,
      wait: (duration) async => waits.add(duration),
    );

    setUpAll(() {
      registerFallbackValue(Shot.plan);
      registerFallbackValue(DateTime(2026));
    });

    setUp(() {
      screens = _MockScreens();
      host = _MockHandshake();
      waits = [];
      when(() => screens.signedInUid()).thenAnswer((_) async => 'u1');
      when(() => screens.prepare()).thenAnswer((_) async {});
      when(() => screens.show(any())).thenAnswer((_) async => null);
      when(() => host.writeUid(any())).thenAnswer((_) async {});
      when(() => host.writeRestEnd(any())).thenAnswer((_) async {});
      when(() => host.request(any())).thenAnswer((_) async {});
      when(() => host.fail(any())).thenAnswer((_) async {});
    });

    test('uid, seed, then each shot shown, settled and asked for', () async {
      await run('today,plan');
      verifyInOrder([
        () => host.writeUid('u1'),
        () => host.request(seedRequest),
        () => screens.prepare(),
        () => screens.show(Shot.plan),
        () => host.request('plan'),
        () => screens.show(Shot.today),
        () => host.request('today'),
      ]);
      expect(waits, [Shot.plan.settle, Shot.today.settle]);
      verifyNever(() => host.fail(any()));
    });

    test('the lock screen hands the host its rest end first', () async {
      final end = DateTime(2026, 12, 16, 9, 44);
      when(() => screens.show(Shot.lock)).thenAnswer((_) async => end);
      await run('lock');
      verifyInOrder([
        () => screens.show(Shot.lock),
        () => host.writeRestEnd(end),
        () => host.request('lock'),
      ]);
      verifyNever(() => host.writeRestEnd(any(that: isNot(end))));
    });

    test('a failure is told to the host and stops the run', () async {
      when(() => screens.show(Shot.today))
          .thenThrow(StateError('Not on screen'));
      await expectLater(run('today,progress'), throwsStateError);
      verify(() => host.fail(any(that: isA<StateError>()))).called(1);
      verifyNever(() => host.request('today'));
      verifyNever(() => screens.show(Shot.progress));
    });

    test('a user the app refuses is told to the host, and nothing is '
        'seeded', () async {
      when(() => screens.signedInUid())
          .thenThrow(StateError('The store capture seeds over its user'));
      await expectLater(run('today'), throwsStateError);
      verify(() => host.fail(any(that: isA<StateError>()))).called(1);
      verifyNever(() => host.writeUid(any()));
      verifyNever(() => host.request(any()));
    });

    test('a bad request is told to the host before anything', () async {
      await expectLater(run('logger'), throwsFormatException);
      verify(() => host.fail(any(that: isA<FormatException>()))).called(1);
      verifyNever(() => screens.signedInUid());
      verifyNever(() => host.request(any()));
    });
  });
}
