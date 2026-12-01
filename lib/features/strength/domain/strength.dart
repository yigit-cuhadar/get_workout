import 'dart:math' as math;

import '../../exercises/domain/vocabulary.dart';
import '../../settings/domain/user_settings.dart';
import '../../workout/domain/exercise_stats.dart';

/// The time ranges of an exercise's e1RM chart and the Body chart; both
/// open on [weeks2].
enum StrengthRange {
  weeks2,
  months6,
  year1,
  all;

  /// Whether this range is locked for a user who has Premium or not
  /// ([premium], null while unknown, never locks): only [weeks2] is free.
  bool lockedFor(bool? premium) => this != weeks2 && premium == false;

  /// The first day shown, from its local midnight; null for [all].
  DateTime? start(DateTime now) => switch (this) {
    weeks2 => DateTime(now.year, now.month, now.day - 14),
    months6 => _monthsBefore(now, 6),
    year1 => _monthsBefore(now, 12),
    all => null,
  };
}

/// [now]'s day [months] months earlier, at midnight; past the end of that
/// month (August 31 to February), its last day.
DateTime _monthsBefore(DateTime now, int months) {
  final month = DateTime(now.year, now.month - months);
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(month.year, month.month, math.min(now.day, lastDay));
}

/// One workout's best estimated one-rep max, in the user's weight unit as
/// `WeightUnitConversion.estimatedFromKg` shows it.
typedef E1rmPoint = ({DateTime date, double value, String workoutId});

/// The workouts of [history] in [range] (see [StrengthRange.start]) that
/// have an e1RM, oldest first, their value in [unit].
List<E1rmPoint> e1rmSeries(
  List<HistoryPoint> history, {
  required StrengthRange range,
  required DateTime now,
  required WeightUnit unit,
}) {
  final start = range.start(now);
  return [
    for (final point in history)
      if (point.bestE1rmKg case final kg?)
        if (start == null || !point.date.isBefore(start))
          (
            date: point.date,
            value: unit.estimatedFromKg(kg),
            workoutId: point.workoutId,
          ),
  ];
}

/// The workouts of [history] from [start] on (all of them when null),
/// newest first.
List<HistoryPoint> sessionsFrom(List<HistoryPoint> history, DateTime? start) =>
    [
      for (final point in history.reversed)
        if (start == null || !point.date.isBefore(start)) point,
    ];

/// The logging type [stats] were most likely kept for, for an exercise no
/// longer in the library: its records tell timed from rep-based and a load
/// from none; assistance and added weight read as a plain load.
LoggingType loggingTypeOf(ExerciseStats stats) {
  final kinds = stats.records.keys.toSet();
  if (kinds.contains(RecordKind.longestDuration)) {
    return kinds.contains(RecordKind.heaviestWeight)
        ? LoggingType.weightDuration
        : LoggingType.duration;
  }
  return kinds.contains(RecordKind.heaviestWeight)
      ? LoggingType.weightReps
      : LoggingType.reps;
}

typedef RecordEntry = ({RecordKind kind, StatRecord record});

/// The order records are listed in.
const recordOrder = [
  RecordKind.bestE1rm,
  RecordKind.heaviestWeight,
  RecordKind.mostReps,
  RecordKind.bestSetVolume,
  RecordKind.longestDuration,
];

/// [stats]' records in [recordOrder]; kinds without one are left out.
List<RecordEntry> orderedRecords(ExerciseStats stats) => [
  for (final kind in recordOrder)
    if (stats.records[kind] case final record?) (kind: kind, record: record),
];

typedef TrainedExercise = ({String exerciseId, DateTime lastTrained});

/// The exercises of [stats] by when they were last done, most recent
/// first; stats with no workout are left out.
List<TrainedExercise> byLastTrained(Map<String, ExerciseStats> stats) {
  final trained = [
    for (final MapEntry(key: id, value: stats) in stats.entries)
      if (stats.last?.date ?? stats.history.lastOrNull?.date case final date?)
        (exerciseId: id, lastTrained: date),
  ];
  return trained..sort((a, b) {
    final byDate = b.lastTrained.compareTo(a.lastTrained);
    return byDate != 0 ? byDate : a.exerciseId.compareTo(b.exerciseId);
  });
}
