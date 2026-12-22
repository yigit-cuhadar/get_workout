import 'package:forge_core/forge_core.dart';

import '../../programs/domain/active_program.dart';
import '../../programs/domain/calendar_date.dart';
import 'exercise_stats.dart';
import 'progression_card.dart';
import 'rest.dart';
import 'set_stopwatch.dart';
import 'set_selection.dart';
import 'workout.dart';
import 'workout_end_notice.dart';

/// Stats as read at finishing: [current] when the server confirmed them,
/// false when they came from the device's cache and may be stale.
typedef StatsRead = ({ExerciseStats? stats, bool current});

/// Workouts that do an exercise, for rebuilding its stats; [complete] is
/// false when there were more than one query returns.
typedef ExerciseWorkouts = ({List<Workout> workouts, bool complete});

/// The workouts doing each exercise, read together: from the server when it
/// answers for all of them quickly ([current]), else from the device's
/// cache, which may lack some.
typedef WorkoutsByExercise = ({
  Map<String, ExerciseWorkouts> workouts,
  bool current,
});

/// A stored workout and whether it has changes the server has not
/// confirmed yet.
typedef StoredWorkout = ({Workout workout, bool pending});

/// Finished workouts (`users/{uid}/workouts`), the stats derived from them
/// (`users/{uid}/exerciseStats`) and, when a workout moves it on, the active
/// program (`users/{uid}.activeProgram`), all written together in one batch.
///
/// Writes only start: Firestore applies them to its local cache at once and
/// sends them whenever the device is online; [isStored] tells later whether
/// the server took them. Stream errors arrive as [Failure]s.
abstract interface class WorkoutRepository {
  /// A new, unused workout id, made on the device.
  String newWorkoutId(String uid);

  /// The stats of [exerciseId], null when there are none (yet); again on
  /// every change.
  Stream<ExerciseStats?> watchStats(String uid, String exerciseId);

  /// The stats of every exercise the user has done, by exercise id; again
  /// on every change.
  Stream<Map<String, ExerciseStats>> watchAllStats(String uid);

  /// The stats of [exerciseIds], read together: from the server when it
  /// answers for all of them quickly, else from the device's cache. Ids whose stats cannot be read at all
  /// (offline and never loaded on this device) are missing from the map.
  Future<Result<Map<String, StatsRead>>> getStats(
    String uid,
    List<String> exerciseIds,
  );

  /// Stores finished [workout] under its id, replaces the stats of each
  /// exercise in [stats] and, with [advance], the active program, in one
  /// batch: the server takes all of it or none.
  Future<Result<void>> saveWorkout(
    String uid,
    Workout workout,
    Map<String, ExerciseStats> stats, {
    ActiveProgram? advance,
  });

  /// Whether the server took workout [id]: true once a [saveWorkout] of it
  /// is acknowledged, even if it was deleted since (on another device),
  /// false when it was refused. For a save started before the app last
  /// restarted, whose answer is lost, whether the server holds it once
  /// every write this device started has been answered. Waits while
  /// offline; fails when the server cannot be asked.
  Future<Result<bool>> isStored(String uid, String id);

  /// The workouts doing [exerciseId], from the server once every write
  /// this device started has been answered; waits while offline.
  Future<Result<ExerciseWorkouts>> workoutsWith(String uid, String exerciseId);

  /// Replaces the stats of [exerciseId]; null removes them.
  Future<Result<void>> saveStats(
    String uid,
    String exerciseId,
    ExerciseStats? stats,
  );

  /// The workouts doing each of [exerciseIds]; see [WorkoutsByExercise].
  Future<Result<WorkoutsByExercise>> workoutsDoing(
    String uid,
    List<String> exerciseIds,
  );

  /// Whether the user has any finished workout: from the server when it
  /// answers quickly, else from the device's cache.
  Future<Result<bool>> hasWorkouts(String uid);

  /// How many workouts the server holds for the user finished [before];
  /// fails when it does not answer quickly. Bounded, so a workout written
  /// while it counts (the one being finished) is never counted.
  Future<Result<int>> countWorkouts(String uid, {required DateTime before});

  /// The finished workouts of program [programId], from the server when it
  /// answers quickly, else from the device's cache.
  Future<Result<List<Workout>>> programWorkouts(String uid, String programId);

  /// The finished workouts started on the local dates [from] to [to], both
  /// included, oldest first; again on every change, the device's cache
  /// first.
  Stream<List<Workout>> watchWorkoutsBetween(
    String uid, {
    required CalendarDate from,
    required CalendarDate to,
  });

  /// Workout [id], null when there is none (or it cannot be read); again on
  /// every change.
  Stream<StoredWorkout?> watchWorkout(String uid, String id);

  /// Replaces stored [workout] and the stats of each exercise in [stats]
  /// (null removes them) in one batch. Like [saveWorkout] it only starts
  /// the write; a refusal arrives on [rejectedEdits].
  Future<Result<void>> updateWorkout(
    String uid,
    Workout workout,
    Map<String, ExerciseStats?> stats,
  );

  /// Removes workout [id] and replaces [stats] as [updateWorkout] does.
  Future<Result<void>> deleteWorkout(
    String uid,
    String id,
    Map<String, ExerciseStats?> stats,
  );

  /// Edits and deletions the server refused after they had started; their
  /// change has left the device's cache again.
  Stream<Failure> get rejectedEdits;
}

/// What the device keeps for a user between launches: the workout in
/// progress, finished ones the server has not confirmed yet, and the
/// exercises whose stats need rebuilding.
class LocalWorkouts extends Equatable {
  const LocalWorkouts({
    this.draft,
    this.rest,
    this.stopwatch,
    this.lastSetAt,
    this.picked,
    this.progression = const ProgressionChoices(),
    this.finished = const [],
    this.staleStats = const {},
    this.refused = const {},
  });

  final Workout? draft;

  /// The rest of [draft]; never without it.
  final Rest? rest;

  /// The stopwatch of a duration set of [draft]; never without it.
  final SetStopwatch? stopwatch;

  /// When a set of [draft] was last ticked done, by this device's clock, or
  /// when a [refused] one had ended until a set is ticked again; never
  /// without it, and never stored anywhere else. See [idleEnd].
  final DateTime? lastSetAt;

  /// What the user last picked in [draft], so the workout opens where they
  /// left it; never without it.
  final SetSelection? picked;

  /// What the user did about today's progression targets in [draft]; empty
  /// without it.
  final ProgressionChoices progression;
  final List<Workout> finished;

  /// Exercise ids whose stats were computed from what the device knew, or
  /// not at all, and are rebuilt from the workouts once online.
  final Set<String> staleStats;

  /// Ids of finished workouts the server refused, brought back to be
  /// finished again; their completion was logged when first finished.
  final Set<String> refused;

  LocalWorkouts copyWith({
    Workout? Function()? draft,
    Rest? Function()? rest,
    SetStopwatch? Function()? stopwatch,
    DateTime? Function()? lastSetAt,
    SetSelection? Function()? picked,
    ProgressionChoices? progression,
    List<Workout>? finished,
    Set<String>? staleStats,
    Set<String>? refused,
  }) => LocalWorkouts(
    draft: draft != null ? draft() : this.draft,
    rest: rest != null ? rest() : this.rest,
    stopwatch: stopwatch != null ? stopwatch() : this.stopwatch,
    lastSetAt: lastSetAt != null ? lastSetAt() : this.lastSetAt,
    picked: picked != null ? picked() : this.picked,
    progression: progression ?? this.progression,
    finished: finished ?? this.finished,
    staleStats: staleStats ?? this.staleStats,
    refused: refused ?? this.refused,
  );

  @override
  List<Object?> get props => [
    draft,
    rest,
    stopwatch,
    lastSetAt,
    picked,
    progression,
    finished,
    staleStats,
    refused,
  ];
}

/// [LocalWorkouts] per user on the device, so a crash or a killed app never
/// loses a set. A user only ever gets their own.
abstract interface class LocalWorkoutStore {
  /// Empty when [uid] has nothing kept. Content that cannot be read is moved
  /// aside, never overwritten, and reported as a failure; while it cannot
  /// be moved, [save] is refused.
  Future<Result<LocalWorkouts>> load(String uid);

  /// Replaces what is kept for [uid], all at once.
  Future<Result<void>> save(String uid, LocalWorkouts workouts);

  /// Deletes everything kept for [uid], unreadable copies included, and
  /// drops a write still waiting.
  Future<Result<void>> remove(String uid);
}
