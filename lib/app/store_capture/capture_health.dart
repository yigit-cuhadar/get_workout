import 'package:forge_core/forge_core.dart';
import 'package:forge_health/forge_health.dart';

/// How many days before today the capture's ride is: a rest day the demo
/// seed (`tool/src/demo_seed.dart`, `healthRideDaysAgo`) leaves free.
const captureRideDaysAgo = 2;

/// The bike ride the store capture's health store holds, so the calendar
/// shows a session read from Apple Health: [captureRideDaysAgo] before
/// [now]'s day, in the morning.
HealthWorkout captureRide(DateTime now) => HealthWorkout(
  id: 'store-capture-ride',
  type: HealthWorkoutType.cycling,
  start: DateTime(now.year, now.month, now.day - captureRideDaysAgo, 7, 40),
  duration: const Duration(minutes: 52),
  distanceMeters: 21400,
  energyKcal: 540,
  averageHeartRate: 134,
  source: 'Apple Watch',
);

/// [_store] with read access to workouts and the [captureRide] as its only
/// workout; steps, sleep and the rest come from [_store] as they are.
class CaptureHealth implements HealthSteps {
  CaptureHealth(this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final HealthSteps _store;
  final DateTime Function() _clock;

  @override
  Future<Result<HealthPermission>> workoutsPermission() async =>
      const Ok(HealthPermission.granted);

  @override
  Future<Result<List<HealthWorkout>>> workouts(
    DateTime first,
    DateTime last,
  ) async {
    final ride = captureRide(_clock());
    final day = DateTime(ride.start.year, ride.start.month, ride.start.day);
    final from = DateTime(first.year, first.month, first.day);
    final to = DateTime(last.year, last.month, last.day);
    return Ok([if (!day.isBefore(from) && !day.isAfter(to)) ride]);
  }

  @override
  Future<Result<HealthAvailability>> availability() => _store.availability();

  @override
  Future<Result<HealthPermission>> permission() => _store.permission();

  @override
  Future<Result<HealthPermission>> requestPermission() =>
      _store.requestPermission();

  @override
  Future<Result<int>> stepsOn(DateTime day) => _store.stepsOn(day);

  @override
  Future<Result<List<DailySteps>>> dailySteps(DateTime first, DateTime last) =>
      _store.dailySteps(first, last);

  @override
  Future<Result<HealthPermission>> sleepPermission() =>
      _store.sleepPermission();

  @override
  Future<Result<List<SleepSample>>> sleepSamples(
    DateTime start,
    DateTime end,
  ) => _store.sleepSamples(start, end);

  @override
  Future<Result<SleepVitals>> vitals(DateTime start, DateTime end) =>
      _store.vitals(start, end);

  @override
  Future<Result<void>> openSettings() => _store.openSettings();
}
