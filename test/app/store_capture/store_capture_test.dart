import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/store_capture/capture_handshake.dart';
import 'package:get_workout/app/store_capture/store_capture.dart';
import 'package:mocktail/mocktail.dart';

class _MockScreens extends Mock implements CaptureScreens {}

class _MockHandshake extends Mock implements CaptureHandshake {}

void main() {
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
      expect(parseShots('exercise_bench,exercises_chest'), [
        Shot.exerciseBench,
        Shot.exercisesChest,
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
        'volume',
        'strength',
        'exercise_bench',
        'exercises_chest',
        'programs',
        'lock',
      ]);
    });
  });

  group('lockDelay', () {
    final now = DateTime(2026, 12, 16, 9, 41);

    test('waits so the rest has 55 s left once captured', () {
      final delay = lockDelay(now.add(const Duration(seconds: 150)), now);
      expect(delay, const Duration(seconds: 89));
      final captured = now.add(delay).add(lockSettle);
      expect(
        now.add(const Duration(seconds: 150)).difference(captured),
        lockRestLeft,
      );
      expect(lockRestLeft, lessThan(const Duration(minutes: 1)));
    });

    test('a short rest is locked at once', () {
      expect(
        lockDelay(now.add(const Duration(seconds: 45)), now),
        Duration.zero,
      );
      expect(lockDelay(now, now), Duration.zero);
    });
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

    setUpAll(() => registerFallbackValue(Shot.plan));

    setUp(() {
      screens = _MockScreens();
      host = _MockHandshake();
      waits = [];
      when(() => screens.signedInUid()).thenAnswer((_) async => 'u1');
      when(() => screens.prepare()).thenAnswer((_) async {});
      when(() => screens.show(any())).thenAnswer((_) async {});
      when(() => host.writeUid(any())).thenAnswer((_) async {});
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

    test('a failure is told to the host and stops the run', () async {
      when(() => screens.show(Shot.today))
          .thenThrow(StateError('Not on screen'));
      await expectLater(run('today,progress'), throwsStateError);
      verify(() => host.fail(any(that: isA<StateError>()))).called(1);
      verifyNever(() => host.request('today'));
      verifyNever(() => screens.show(Shot.progress));
    });

    test('a bad request is told to the host before anything', () async {
      await expectLater(run('logger'), throwsFormatException);
      verify(() => host.fail(any(that: isA<FormatException>()))).called(1);
      verifyNever(() => screens.signedInUid());
      verifyNever(() => host.request(any()));
    });
  });
}
