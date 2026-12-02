import 'dart:math' as math;

import 'package:forge_core/forge_core.dart';

import '../../exercises/domain/vocabulary.dart';
import '../../programs/domain/program.dart';
import 'exercise_stats.dart';
import 'set_logging.dart';
import 'workout.dart';

/// The best of [sets]' working sets for [type], or null without one: the
/// heaviest (the least assistance for an assisted exercise), then the most
/// reps, then the longest.
WorkoutSet? bestSet(List<WorkoutSet> sets, LoggingType type) {
  WorkoutSet? best;
  for (final set in sets) {
    if (set.isWarmup) continue;
    if (best == null || _compare(set, best, type) > 0) best = set;
  }
  return best;
}

/// Above zero when [a] is better than [b]; see [bestSet].
int _compare(WorkoutSet a, WorkoutSet b, LoggingType type) {
  if (type.logsWeight) {
    final kg = (a.weightKg ?? 0).compareTo(b.weightKg ?? 0);
    if (kg != 0) return type == LoggingType.assistedBodyweight ? -kg : kg;
  }
  final reps = (a.reps ?? 0).compareTo(b.reps ?? 0);
  if (reps != 0) return reps;
  return (a.durationS ?? 0).compareTo(b.durationS ?? 0);
}

/// Why today's target is what it is.
enum ProgressionReason {
  /// Every set reached the top of the range without Max or Failed effort:
  /// one step up, reps back to the bottom.
  stepUp,

  /// Some sets fell short of the top: the same load, one more rep on them.
  addRep,

  /// Every set reached the top but one was at Max or Failed: repeat it.
  heldAtLimit,

  /// Below the range or Failed two workouts in a row: the same again. Also
  /// a third in a row at a weight the step cannot lighten.
  hold,

  /// Three in a row: 10 % lighter, down to one step.
  deload,

  /// A timed set: 5 s longer.
  addTime,

  /// Reps without a load to add: one more rep.
  addBodyweightRep,

  /// No rep range to progress through: last time's values.
  repeatLast,
}

/// Today's target for an exercise, derived from its last workout; see
/// [progressionTarget].
class ProgressionTarget extends Equatable {
  const ProgressionTarget({
    required this.sets,
    required this.reason,
    this.setsDone = 0,
    this.topReps,
    this.range,
  });

  /// The values for each non-warm-up set of last time in order, as the
  /// suggestion of the working set at that position (a drop set keeps its
  /// values).
  final List<SetValues> sets;
  final ProgressionReason reason;

  /// How many working sets last time had and the top of the rep range:
  /// what the reason is told with.
  final int setsDone;
  final int? topReps;

  /// The program's rep range, shown as the reps of a step up.
  final ({int low, int high})? range;

  /// The heaviest weight asked, null when no set has one.
  double? get weightKg {
    final weights = [
      for (final set in sets)
        if (set.weightKg != null && set.weightKg! > 0) set.weightKg!,
    ];
    return weights.isEmpty ? null : weights.reduce(math.max);
  }

  /// The reps asked: the range a step up goes back to, else the lowest
  /// and highest of the sets; null for timed sets.
  ({int low, int high})? get reps {
    if (reason == ProgressionReason.stepUp && range != null) return range;
    final reps = [
      for (final set in sets)
        if (set.reps != null) set.reps!,
    ];
    return reps.isEmpty
        ? null
        : (low: reps.reduce(math.min), high: reps.reduce(math.max));
  }

  /// The longest duration asked, null for rep sets.
  int? get durationS {
    final durations = [
      for (final set in sets)
        if (set.durationS != null) set.durationS!,
    ];
    return durations.isEmpty ? null : durations.reduce(math.max);
  }

  @override
  List<Object?> get props => [sets, reason, setsDone, topReps, range];
}

/// How much sooner a target is a deload than a hold: workouts in a row
/// that missed.
const _holdAfter = 2;
const _deloadAfter = 3;

/// Today's target for an exercise of [type] from its [stats]: null without a
/// last workout or without a working set to base it on. [repMin] and
/// [repMax] are the program item's rep range (a free workout has none) and
/// [stepKg] the weight step (see [progressionStep]).
///
/// Per working set of last time: every set at the top of the range and none
/// at Max or Failed effort goes one step up with reps back at the bottom;
/// otherwise the same weight with one more rep on the sets below the top.
/// Workouts in a row at that weight that ended below the range or Failed
/// hold it from the second, and from the third make it 10 % lighter,
/// rounded to the step. Timed sets add 5 s, reps without a load one rep,
/// and without a range the target is last time's.
///
/// A workout misses when it ended below the range or had a Failed set
/// ([HistoryPoint.failed] for the ones before the latest, whose best set
/// tells the range; with no range only Failed misses).
ProgressionTarget? progressionTarget({
  required LoggingType type,
  required ExerciseStats? stats,
  required double stepKg,
  int? repMin,
  int? repMax,
}) {
  final last = stats?.last;
  if (stats == null || last == null) return null;
  final sets = [
    for (final set in last.sets)
      if (!set.isWarmup) set,
  ];
  if (sets.isEmpty) return null;
  SetValues same(WorkoutSet set) =>
      (weightKg: set.weightKg, reps: set.reps, durationS: set.durationS);
  ProgressionTarget target(
    ProgressionReason reason,
    SetValues Function(WorkoutSet set) change, {
    int? top,
  }) => ProgressionTarget(
    sets: [
      for (final set in sets)
        set.type == SetType.drop ? same(set) : change(set),
    ],
    reason: reason,
    setsDone: sets.length,
    topReps: top,
  );

  if (type.isDurationBased) {
    return target(
      ProgressionReason.addTime,
      (set) => (
        weightKg: set.weightKg,
        reps: null,
        durationS: set.durationS == null
            ? null
            : math.min(
                set.durationS! + _extraSeconds,
                WorkoutLimits.maxDurationS,
              ),
      ),
    );
  }
  final lifted =
      type.logsLoad &&
      sets.any((set) => set.weightKg != null && set.weightKg! > 0);
  if (!lifted) {
    return target(
      ProgressionReason.addBodyweightRep,
      (set) => (
        weightKg: set.weightKg,
        reps: set.reps == null
            ? null
            : math.min(set.reps! + 1, WorkoutLimits.maxReps),
        durationS: null,
      ),
    );
  }

  final core = [
    for (final set in sets)
      if (set.type == SetType.normal && set.reps != null) set,
  ];
  if (core.isEmpty) return null;
  final range = repMin != null && repMax != null
      ? (low: repMin, high: repMax)
      : null;
  final heaviest = core.map((set) => set.weightKg ?? 0).reduce(math.max);
  final failed = sets.any((set) => set.toFailure);
  final misses = _missesInARow(
    last,
    stats.history,
    heaviest: heaviest,
    repMin: repMin,
    latestMissed:
        failed || (repMin != null && core.every((set) => set.reps! < repMin)),
  );

  if (misses >= _deloadAfter) {
    bool getsLighter(WorkoutSet set) {
      final kg = set.weightKg;
      if (kg == null) return false;
      return (_deloaded(kg, stepKg) ?? kg) < kg;
    }

    final lowers = sets.any(
      (set) => set.type != SetType.drop && getsLighter(set),
    );
    // At the lightest the step leaves there is nothing to take off, so the
    // workout is repeated instead of being offered as a lighter one.
    if (!lowers) {
      return target(ProgressionReason.hold, (set) => same(set), top: repMax);
    }
    return target(
      ProgressionReason.deload,
      (set) => (
        weightKg: _deloaded(set.weightKg, stepKg),
        reps: repMin ?? set.reps,
        durationS: null,
      ),
      top: repMax,
    );
  }
  if (misses >= _holdAfter) {
    return target(ProgressionReason.hold, (set) => same(set), top: repMax);
  }
  if (repMax == null) {
    return target(ProgressionReason.repeatLast, (set) => same(set));
  }
  if (core.every((set) => set.reps! >= repMax)) {
    if (failed || core.any((set) => set.rir == 0)) {
      return target(
        ProgressionReason.heldAtLimit,
        (set) => same(set),
        top: repMax,
      );
    }
    return ProgressionTarget(
      sets: [
        for (final set in sets)
          set.type == SetType.drop
              ? same(set)
              : (
                  weightKg: (set.weightKg ?? 0) + stepKg,
                  reps: repMin ?? repMax,
                  durationS: null,
                ),
      ],
      reason: ProgressionReason.stepUp,
      setsDone: sets.length,
      topReps: repMax,
      range: range,
    );
  }
  return target(
    ProgressionReason.addRep,
    (set) => (
      weightKg: set.weightKg,
      reps: set.reps == null
          ? null
          : set.reps! < repMax
          ? set.reps! + 1
          : set.reps,
      durationS: null,
    ),
    top: repMax,
  );
}

const _extraSeconds = 5;

/// [kg] 10 % lighter rounded to a multiple of [stepKg], and at least one
/// step lighter. One step is the lightest target there is: a weight at or
/// under it stays as it is, rather than becoming no weight at all.
double? _deloaded(double? kg, double stepKg) {
  if (kg == null || kg <= 0) return kg;
  final rounded = (kg * 0.9 / stepKg).round() * stepKg;
  final lighter = rounded < kg ? rounded : kg - stepKg;
  return lighter < stepKg ? math.min(kg, stepKg) : lighter;
}

/// How many workouts in a row, the latest first, ended below the range or
/// Failed at [heaviest]'s weight (the latest's [latestMissed], the ones
/// before from their best set in [history]).
int _missesInARow(
  LastSession last,
  List<HistoryPoint> history, {
  required double heaviest,
  required int? repMin,
  required bool latestMissed,
}) {
  if (!latestMissed) return 0;
  var misses = 1;
  final before = [
    for (final point in history)
      if (point.workoutId != last.workoutId && point.date.isBefore(last.date))
        point,
  ];
  for (final point in before.reversed) {
    final best = point.bestSet;
    final sameWeight =
        best?.weightKg != null && (best!.weightKg! - heaviest).abs() <= 0.01;
    final belowRange =
        repMin != null && best?.reps != null && best!.reps! < repMin;
    if (!sameWeight || !(point.failed || belowRange)) break;
    misses++;
  }
  return misses;
}
