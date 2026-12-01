import 'package:forge_core/forge_core.dart';

import '../../strength/domain/strength.dart';
import '../../workout/domain/exercise_stats.dart';
import '../../workout/domain/workout_repository.dart';

/// How a value in kg moved over a card's weeks: [kg] over [weeks].
typedef KgChange = ({double kg, int weeks});

/// The window of the Progress tab's cards; longer history is on the chart
/// pages.
const progressCardRange = StrengthRange.weeks2;

/// How many weeks [progressCardRange] covers.
const progressCardWeeks = 2;

/// The whole weeks from [first] to [last], 1 to [progressCardWeeks]: a
/// change within a week still reads "in 1 week".
int changeWeeks(DateTime first, DateTime last) =>
    (last.difference(first).inDays / 7).round().clamp(1, progressCardWeeks);

/// The exercise the Progress tab's Strength card shows: its latest
/// workout's best estimated one-rep max, in kg, its [change] since the
/// first one of [progressCardRange] (null with a single one there) and its
/// [trend], the bests of that window, oldest first.
class StrengthHighlight extends Equatable {
  const StrengthHighlight({
    required this.exerciseId,
    required this.e1rmKg,
    this.change,
    this.trend = const [],
  });

  final String exerciseId;
  final double e1rmKg;
  final KgChange? change;
  final List<double> trend;

  @override
  List<Object?> get props => [exerciseId, e1rmKg, change, trend];
}

/// The most recently trained exercise of [stats] that has an estimated
/// one-rep max (ties by id), as of [now]; null when none has.
StrengthHighlight? strengthHighlight(
  Map<String, ExerciseStats> stats, {
  required DateTime now,
}) {
  ({String id, List<HistoryPoint> points})? newest;
  for (final MapEntry(key: id, value: stats) in stats.entries) {
    final points = [
      for (final point in stats.history)
        if (point.bestE1rmKg != null) point,
    ];
    if (points.isEmpty) continue;
    final order = switch (newest) {
      null => 1,
      final newest => switch (points.last.date.compareTo(
        newest.points.last.date,
      )) {
        0 => newest.id.compareTo(id),
        final byDate => byDate,
      },
    };
    if (order > 0) newest = (id: id, points: points);
  }
  if (newest == null) return null;
  final latest = newest.points.last;
  final start = progressCardRange.start(now)!;
  final recent = [
    for (final point in newest.points)
      if (!point.date.isBefore(start)) point,
  ];
  final first = recent.firstOrNull;
  return StrengthHighlight(
    exerciseId: newest.id,
    e1rmKg: latest.bestE1rmKg!,
    change: first == null || identical(first, latest)
        ? null
        : (
            kg: latest.bestE1rmKg! - first.bestE1rmKg!,
            weeks: changeWeeks(first.date, latest.date),
          ),
    trend: [for (final point in recent) point.bestE1rmKg!],
  );
}

/// How many weeks back the Strength card's choices reach.
const strengthCardWeeks = 8;

/// An exercise the Strength card can show: it has an estimated one-rep max
/// and was trained, with one, in the last [strengthCardWeeks] weeks, in
/// [sessions] workouts, the latest on [last].
class StrengthCandidate extends Equatable {
  const StrengthCandidate({
    required this.exerciseId,
    required this.sessions,
    required this.last,
  });

  final String exerciseId;
  final int sessions;
  final DateTime last;

  @override
  List<Object?> get props => [exerciseId, sessions, last];
}

/// The [StrengthCandidate]s of [stats] as of [now], in no set order.
List<StrengthCandidate> strengthCandidates(
  Map<String, ExerciseStats> stats, {
  required DateTime now,
}) {
  final start = DateTime(now.year, now.month, now.day - 7 * strengthCardWeeks);
  return [
    for (final MapEntry(key: id, value: stats) in stats.entries)
      if ([
            for (final point in stats.history)
              if (point.bestE1rmKg != null && !point.date.isBefore(start))
                point,
          ]
          case [..., final latest] && final recent)
        StrengthCandidate(
          exerciseId: id,
          sessions: recent.length,
          last: latest.date,
        ),
  ];
}

/// [candidates] in the order "Automatic" prefers them: the lowest
/// catalogue popularity first, exercises without one (custom, retired)
/// after, then the one trained last, then by id.
List<StrengthCandidate> strengthCandidatesByPopularity(
  Iterable<StrengthCandidate> candidates, {
  required int? Function(String exerciseId) popularityOf,
}) => [...candidates]
  ..sort((a, b) {
    final (pa, pb) = (popularityOf(a.exerciseId), popularityOf(b.exerciseId));
    final byPopularity = switch ((pa, pb)) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final pa?, final pb?) => pa.compareTo(pb),
    };
    if (byPopularity != 0) return byPopularity;
    final byDate = b.last.compareTo(a.last);
    return byDate != 0 ? byDate : a.exerciseId.compareTo(b.exerciseId);
  });

/// A user's exercise stats as of [now], for the Strength card.
class StrengthHighlights extends Equatable {
  const StrengthHighlights(this.stats, {required this.now});

  final Map<String, ExerciseStats> stats;
  final DateTime now;

  /// Whether the user has finished a workout.
  bool get trained => stats.isNotEmpty;

  List<StrengthCandidate> get candidates => strengthCandidates(stats, now: now);

  /// The most recently trained exercise's [StrengthHighlight].
  StrengthHighlight? get latest => strengthHighlight(stats, now: now);

  /// [exerciseId]'s [StrengthHighlight]; null without an e1RM.
  StrengthHighlight? of(String exerciseId) =>
      strengthHighlight({exerciseId: ?stats[exerciseId]}, now: now);

  @override
  List<Object?> get props => [stats, now];
}

/// [StrengthHighlights] of user [String], again on every change.
class WatchStrengthHighlights {
  const WatchStrengthHighlights(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final WorkoutRepository _repository;
  final DateTime Function() _clock;

  Stream<StrengthHighlights> call(String uid) => _repository
      .watchAllStats(uid)
      .map((stats) => StrengthHighlights(stats, now: _clock()));
}
