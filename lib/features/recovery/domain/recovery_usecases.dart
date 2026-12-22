import '../../programs/domain/calendar_date.dart';
import '../../workout/domain/history_usecases.dart';
import '../../workout/domain/workout.dart';
import 'recovery.dart';

/// The stored workouts that started within [RecoveryRules.window] of
/// [clock]'s now, again on every change: a range on one field, as the
/// calendar reads, from the local midnight of the first day that can hold
/// one to the end of tomorrow, so a workout started after midnight still
/// arrives without the query being made again.
class WatchRecoveryWorkouts {
  const WatchRecoveryWorkouts(this._watchWorkouts, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final WatchWorkoutsBetween _watchWorkouts;
  final DateTime Function() _clock;

  Stream<List<Workout>> call(String uid) {
    final today = CalendarDate.of(_clock());
    return _watchWorkouts((
      uid: uid,
      from: today.addDays(-RecoveryRules.window.inDays),
      to: today.addDays(1),
    ));
  }
}

/// The recovery at [now] from the [stored] workouts and the [active] one
/// in progress, whose done sets count as done just now unless it has an
/// end. A stored copy of the active workout is left out, so no set counts
/// twice.
class GetRecovery {
  const GetRecovery();

  Recovery call({
    required List<Workout> stored,
    Workout? active,
    required DateTime now,
  }) => recoveryOf([
    for (final workout in stored)
      if (workout.id != active?.id) workout,
    ?active,
  ], now: now);
}
