import 'package:forge_core/forge_core.dart';

import '../../exercises/domain/vocabulary.dart';
import '../../workout/domain/workout.dart';

/// How ready a muscle is to be trained.
enum Readiness { ready, recovering, tired }

/// The numbers of the recovery model (SPEC.md, "Premium scope").
abstract final class RecoveryRules {
  static const mainShare = 1.0;
  static const secondaryShare = 0.5;

  /// Max or Failed effort (no reps in reserve, or to failure).
  static const hardEffort = 1.2;

  /// Easy effort: [easyRir] or more reps in reserve.
  static const easyEffort = 0.7;
  static const easyRir = 4;

  /// How long a set's contribution takes to fade to nothing.
  static const largeFade = Duration(hours: 72);
  static const smallFade = Duration(hours: 48);
  static const largeMuscles = {
    Muscle.pec,
    Muscle.lat,
    Muscle.quads,
    Muscle.hamstring,
    Muscle.glute,
  };

  /// Sets older than this no longer count for any muscle.
  static const window = largeFade;

  static const tiredFrom = 4.0;
  static const recoveringFrom = 1.0;

  static Duration fadeOf(Muscle muscle) =>
      largeMuscles.contains(muscle) ? largeFade : smallFade;

  static Readiness readinessOf(double fatigue) => fatigue >= tiredFrom
      ? Readiness.tired
      : fatigue >= recoveringFrom
      ? Readiness.recovering
      : Readiness.ready;

  static double effortOf(WorkoutSet set) {
    final rir = set.rir;
    if (set.toFailure || rir == 0) return hardEffort;
    if (rir != null && rir >= easyRir) return easyEffort;
    return 1;
  }
}

/// One muscle's fatigue now and when it will have fallen under
/// [RecoveryRules.recoveringFrom].
class MuscleRecovery extends Equatable {
  const MuscleRecovery(this.muscle, this.fatigue, this.readyIn);

  final Muscle muscle;
  final double fatigue;

  /// Zero for a muscle that is already ready.
  final Duration readyIn;

  Readiness get readiness => RecoveryRules.readinessOf(fatigue);

  @override
  List<Object?> get props => [muscle, fatigue, readyIn];
}

/// Every muscle's recovery at one moment.
class Recovery extends Equatable {
  const Recovery(this.muscles);

  /// All muscles, in vocabulary order.
  final List<MuscleRecovery> muscles;

  MuscleRecovery of(Muscle muscle) => muscles[muscle.index];

  /// The muscles that are not ready, most fatigued first.
  List<MuscleRecovery> get notReady =>
      [
        for (final recovery in muscles)
          if (recovery.readiness != Readiness.ready) recovery,
      ]..sort((a, b) {
        final byFatigue = b.fatigue.compareTo(a.fatigue);
        return byFatigue != 0
            ? byFatigue
            : a.muscle.index.compareTo(b.muscle.index);
      });

  /// The most fatigued muscle that is not ready; null when all are.
  MuscleRecovery? get mostFatigued => notReady.firstOrNull;

  @override
  List<Object?> get props => [muscles];
}

/// One working set's share of fatigue for one muscle: [amount] at its
/// start, [hours] before now, fading over [fadeHours].
typedef _Share = ({double amount, double startHours, double fadeHours});

/// Fatigue per muscle at [now] from the done working sets of [workouts]
/// within [RecoveryRules.window]. A finished workout's sets count at its
/// finish (sets carry no time of their own), one still running at [now].
/// Warm-ups never count; a drop set is one set.
Recovery recoveryOf(Iterable<Workout> workouts, {required DateTime now}) {
  final shares = {for (final muscle in Muscle.values) muscle: <_Share>[]};
  for (final workout in workouts) {
    final at = workout.finishedAt ?? now;
    // A clock a little behind the set's does not make it newer than now.
    final startHours = at.isAfter(now)
        ? 0.0
        : -now.difference(at).inMicroseconds / Duration.microsecondsPerHour;
    for (final exercise in workout.exercises) {
      for (final set in exercise.doneSets) {
        if (set.isWarmup) continue;
        final effort = RecoveryRules.effortOf(set);
        for (final (muscles, share) in [
          (exercise.mainMuscles, RecoveryRules.mainShare),
          (exercise.secondaryMuscles, RecoveryRules.secondaryShare),
        ]) {
          for (final muscle in muscles) {
            final fadeHours = RecoveryRules.fadeOf(muscle).inHours.toDouble();
            if (startHours + fadeHours <= 0) continue;
            shares[muscle]!.add((
              amount: share * effort,
              startHours: startHours,
              fadeHours: fadeHours,
            ));
          }
        }
      }
    }
  }
  return Recovery([
    for (final muscle in Muscle.values) _recoveryOf(muscle, shares[muscle]!),
  ]);
}

MuscleRecovery _recoveryOf(Muscle muscle, List<_Share> shares) {
  double fatigueAt(double hours) {
    var total = 0.0;
    for (final (:amount, :startHours, :fadeHours) in shares) {
      final left = 1 - (hours - startHours) / fadeHours;
      if (left > 0) total += amount * left;
    }
    return total;
  }

  final now = fatigueAt(0);
  if (now < RecoveryRules.recoveringFrom) {
    return MuscleRecovery(muscle, now, Duration.zero);
  }
  // Fatigue only falls, and in straight lines between the moments a
  // share has faded out, so walk those and cross the line under 1 there.
  final ends = {
    for (final share in shares) share.startHours + share.fadeHours,
  }.where((end) => end > 0).toList()..sort();
  var from = 0.0;
  var fromFatigue = now;
  for (final end in ends) {
    final endFatigue = fatigueAt(end);
    if (endFatigue < RecoveryRules.recoveringFrom) {
      final hours =
          from +
          (fromFatigue - RecoveryRules.recoveringFrom) /
              (fromFatigue - endFatigue) *
              (end - from);
      return MuscleRecovery(
        muscle,
        now,
        Duration(microseconds: (hours * Duration.microsecondsPerHour).round()),
      );
    }
    from = end;
    fromFatigue = endFatigue;
  }
  return MuscleRecovery(muscle, now, Duration.zero);
}
