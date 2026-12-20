import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_health/forge_health.dart';
import 'package:get_workout/app/store_capture/capture_health.dart';
import 'package:get_workout/features/cardio/domain/cardio_type.dart';
import 'package:get_workout/features/cardio/domain/health_cardio.dart';

void main() {
  final now = DateTime(2026, 12, 1, 9);
  final store = FakeHealthSteps(
    permissionStatus: HealthPermission.granted,
    clock: () => now,
  );
  final health = CaptureHealth(store, clock: () => now);

  test('workouts are readable and hold the ride, two days ago, as an '
      'outdoor ride read from the health store', () async {
    expect(
      await health.workoutsPermission(),
      const Ok(HealthPermission.granted),
    );
    final read = await health.workouts(DateTime(2026, 11, 1), now);
    final ride = read.valueOrNull!.single;
    expect(ride.start, DateTime(2026, 11, 29, 7, 40));
    final session = healthSession(ride)!;
    expect(session.type, CardioType.outdoorCycle);
    expect(session.fromHealth, isTrue);
  });

  test('a range without its day holds no workout', () async {
    final read = await health.workouts(DateTime(2026, 11, 30), now);
    expect(read.valueOrNull, isEmpty);
  });

  test('steps come from the store as they are', () async {
    expect((await health.permission()).valueOrNull, HealthPermission.granted);
    expect(
      (await health.stepsOn(now)).valueOrNull,
      (await store.stepsOn(now)).valueOrNull,
    );
  });
}
