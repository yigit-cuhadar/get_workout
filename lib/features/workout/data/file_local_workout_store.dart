import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:forge_core/forge_core.dart';

import '../../programs/domain/program.dart';
import '../domain/progression_card.dart';
import '../domain/rest.dart';
import '../domain/set_selection.dart';
import '../domain/set_stopwatch.dart';
import '../domain/workout.dart';
import '../domain/workout_repository.dart';
import 'workout_maps.dart';

/// Keeps each user's [LocalWorkouts] in a JSON file of its own, named by the
/// user's id, in [directory]. Writes run one at a time and only the latest
/// content of a burst is written; each replaces the file at once (write a
/// temporary file, then rename), so a crash mid-write leaves the previous
/// version, and moving a workout from in progress to finished is one write.
///
/// A file that cannot be read, or is of an unknown version, is renamed to
/// `<name>.unreadable-<time>` and never overwritten; while that rename
/// fails, saves for its user are refused.
class FileLocalWorkoutStore implements LocalWorkoutStore {
  FileLocalWorkoutStore(this._directory, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;

  /// Content waiting to be written per user.
  final _next = <String, String>{};

  /// Users whose unreadable file is still in place.
  final _blocked = <String>{};
  Future<void> _tail = Future.value();

  /// Fields added later are optional, so a newer file of this version
  /// still reads in an older app, which leaves them out.
  static const version = 2;

  @override
  Future<Result<LocalWorkouts>> load(String uid) => guard(() async {
    await _tail;
    final file = await _file(uid);
    if (FileSystemEntity.typeSync(file.path) == FileSystemEntityType.notFound) {
      return const LocalWorkouts();
    }
    try {
      final json = jsonDecode(await file.readAsString());
      final workouts = json is Map && json['uid'] == uid
          ? fromJson(json, now: _clock())
          : null;
      if (workouts == null) throw const FormatException('unknown content');
      _blocked.remove(uid);
      return workouts;
    } on Object catch (error, stack) {
      Log.e('workout', 'kept workouts unreadable', error, stack);
      _blocked.add(uid);
      final aside =
          '${file.path}.unreadable-${_clock().millisecondsSinceEpoch}';
      await file.rename(aside);
      _blocked.remove(uid);
      throw UnknownFailure('kept workouts unreadable; moved to $aside', error);
    }
  });

  @override
  Future<Result<void>> save(String uid, LocalWorkouts workouts) {
    if (_blocked.contains(uid)) {
      return Future.value(
        const Err(UnknownFailure('unreadable kept workouts in the way')),
      );
    }
    _next[uid] = jsonEncode(toJson(uid, workouts));
    final run = _tail.then((_) => _flush(uid));
    _tail = run.catchError((Object _) {});
    return guard(() => run);
  }

  @override
  Future<Result<void>> remove(String uid) {
    _next.remove(uid);
    final run = _tail.then((_) async {
      final file = await _file(uid);
      final directory = file.parent;
      if (!directory.existsSync()) return;
      final name = file.uri.pathSegments.last;
      await for (final entity in directory.list()) {
        final entry = entity.uri.pathSegments.last;
        if (entry == name || entry.startsWith('$name.')) await entity.delete();
      }
    });
    _tail = run.catchError((Object _) {});
    return guard(() => run);
  }

  /// Writes what is waiting for [uid], unless an earlier flush already did.
  Future<void> _flush(String uid) async {
    final content = _next.remove(uid);
    if (content == null) return;
    final file = await _file(uid);
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(content, flush: true);
    await temporary.rename(file.path);
  }

  Future<File> _file(String uid) async {
    final directory = await _directory();
    // Firebase uids are letters and digits; anything else is replaced.
    final name = uid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${directory.path}/workouts_$name.json');
  }

  static Map<String, Object?> toJson(String uid, LocalWorkouts workouts) => {
    'version': version,
    'uid': uid,
    'draft': ?switch (workouts.draft) {
      final draft? => _workoutToJson(draft),
      null => null,
    },
    'rest': ?switch (workouts.rest) {
      final rest? when workouts.draft != null => _restToJson(rest),
      _ => null,
    },
    'stopwatch': ?switch (workouts.stopwatch) {
      final stopwatch? when workouts.draft != null => _stopwatchToJson(
        stopwatch,
      ),
      _ => null,
    },
    'lastSetAt': ?switch (workouts.lastSetAt) {
      final at? when workouts.draft != null => at.millisecondsSinceEpoch,
      _ => null,
    },
    'picked': ?switch (workouts.picked) {
      final picked? when workouts.draft != null => {
        'exercise': picked.exercise,
        'set': ?picked.set,
      },
      _ => null,
    },
    'progression': ?switch (workouts.progression) {
      final choices when workouts.draft != null && choices.isNotEmpty => {
        'hidden': [...choices.hidden],
        'undone': [...choices.undone],
        if (choices.lockDismissed) 'lockDismissed': true,
      },
      _ => null,
    },
    'finished': [for (final w in workouts.finished) _workoutToJson(w)],
    'staleStats': [...workouts.staleStats],
    if (workouts.refused.isNotEmpty) 'refused': [...workouts.refused],
  };

  /// Null for an unknown version or content that is not a known shape.
  /// A rest that cannot be believed at [now] is left out.
  static LocalWorkouts? fromJson(
    Map<Object?, Object?> json, {
    required DateTime now,
  }) {
    if (json['version'] != version) return null;
    final draft = json['draft'];
    final finished = json['finished'];
    final stale = json['staleStats'];
    if (finished is! List || stale is! List) return null;
    final parsedDraft = draft == null ? null : _workoutFromJson(draft);
    final parsedFinished = [for (final w in finished) _workoutFromJson(w)];
    if ((draft != null && parsedDraft == null) ||
        parsedFinished.contains(null)) {
      return null;
    }
    return LocalWorkouts(
      draft: parsedDraft,
      rest: parsedDraft == null
          ? null
          : _restFromJson(json['rest'], parsedDraft, now),
      stopwatch: parsedDraft == null
          ? null
          : _stopwatchFromJson(json['stopwatch'], parsedDraft, now),
      lastSetAt: switch (json['lastSetAt']) {
        final int ms when parsedDraft != null && ms.abs() <= _maxEpochMs =>
          DateTime.fromMillisecondsSinceEpoch(ms),
        _ => null,
      },
      picked: parsedDraft == null
          ? null
          : _pickedFromJson(json['picked'], parsedDraft),
      progression: parsedDraft == null
          ? const ProgressionChoices()
          : _progressionFromJson(json['progression'], parsedDraft),
      finished: [for (final w in parsedFinished) w!],
      staleStats: {
        for (final id in stale)
          if (id is String) id,
      },
      refused: {
        if (json['refused'] case final List<Object?> refused)
          for (final id in refused)
            if (id is String) id,
      },
    );
  }

  static Map<String, Object?> _restToJson(Rest rest) => {
    'endsAt': rest.endsAt.millisecondsSinceEpoch,
    if (rest.after case final after?) ...{
      'exercise': after.exercise,
      'set': after.set,
    },
  };

  /// Null for anything without a believable end (not more than
  /// [maxRestAhead] after [now]); a set that is not in [draft] is dropped.
  /// A rest is never worth losing a workout over, so this never throws.
  static Rest? _restFromJson(Object? json, Workout draft, DateTime now) {
    if (json is! Map) return null;
    final endsAt = json['endsAt'];
    // Beyond what DateTime holds, and long past or far ahead anyway.
    if (endsAt is! int || endsAt.abs() > _maxEpochMs) return null;
    final end = DateTime.fromMillisecondsSinceEpoch(endsAt);
    if (end.isAfter(now.add(maxRestAhead))) return null;
    final exercise = WorkoutMaps.whole(json['exercise']);
    final set = WorkoutMaps.whole(json['set']);
    final known =
        exercise != null &&
        set != null &&
        exercise >= 0 &&
        set >= 0 &&
        exercise < draft.exercises.length &&
        set < draft.exercises[exercise].sets.length;
    return Rest(
      endsAt: end,
      after: known ? (exercise: exercise, set: set) : null,
    );
  }

  static Map<String, Object?> _stopwatchToJson(SetStopwatch stopwatch) => {
    'exercise': stopwatch.set.exercise,
    'set': stopwatch.set.set,
    'exerciseId': stopwatch.exerciseId,
    'begunAt': stopwatch.begunAt.millisecondsSinceEpoch,
    'unilateral': stopwatch.unilateral,
    'side': stopwatch.side.name,
    'rightS': ?stopwatch.rightS,
    'pausedAt': ?stopwatch.pausedAt?.millisecondsSinceEpoch,
    'pausedForMs': stopwatch.pausedFor.inMilliseconds,
    'goalS': ?stopwatch.goalS,
  };

  /// Null for anything that is not a believable stopwatch of a timed set of
  /// [draft] still to do: begun after [now] (the device clock was set
  /// back), paused before it began or after [now], a left side without
  /// the right one's time, or a time beyond what a set can hold. Never
  /// throws, as a stopwatch is never worth losing a workout over.
  static SetStopwatch? _stopwatchFromJson(
    Object? json,
    Workout draft,
    DateTime now,
  ) {
    if (json is! Map) return null;
    final exercise = WorkoutMaps.whole(json['exercise']);
    final set = WorkoutMaps.whole(json['set']);
    final begun = json['begunAt'];
    final pausedMs = json['pausedAt'];
    final pausedForMs = WorkoutMaps.whole(json['pausedForMs']);
    final side = StopwatchSide.values.asNameMap()[json['side']];
    final unilateral = json['unilateral'];
    final rightS = WorkoutMaps.whole(json['rightS']);
    final goalS = WorkoutMaps.whole(json['goalS']);
    final owner = exercise == null || exercise < 0
        ? null
        : draft.exercises.elementAtOrNull(exercise);
    final target = set == null || set < 0
        ? null
        : owner?.sets.elementAtOrNull(set);
    if (owner == null ||
        target == null ||
        target.done ||
        !owner.loggingType.isDurationBased ||
        json['exerciseId'] != owner.exerciseId ||
        side == null ||
        unilateral is! bool ||
        begun is! int ||
        begun.abs() > _maxEpochMs ||
        pausedForMs == null ||
        pausedForMs < 0 ||
        (pausedMs != null &&
            (pausedMs is! int || pausedMs.abs() > _maxEpochMs)) ||
        (rightS != null &&
            (rightS < 0 || rightS > WorkoutLimits.maxDurationS)) ||
        (side == StopwatchSide.left && (!unilateral || rightS == null))) {
      return null;
    }
    final begunAt = DateTime.fromMillisecondsSinceEpoch(begun);
    final pausedAt = pausedMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(pausedMs as int);
    if (begunAt.isAfter(now.add(const Duration(minutes: 1))) ||
        (pausedAt != null &&
            (pausedAt.isBefore(begunAt) || pausedAt.isAfter(now)))) {
      return null;
    }
    return SetStopwatch(
      set: (exercise: exercise!, set: set!),
      exerciseId: owner.exerciseId,
      begunAt: begunAt,
      unilateral: unilateral,
      side: side,
      rightS: rightS,
      pausedAt: pausedAt,
      pausedFor: Duration(milliseconds: pausedForMs),
      goalS: goalS,
    );
  }

  /// Null for anything that does not point into [draft]: an exercise of
  /// it and one of its sets, or no set of one that has none. Never throws.
  static SetSelection? _pickedFromJson(Object? json, Workout draft) {
    if (json is! Map) return null;
    final exercise = WorkoutMaps.whole(json['exercise']);
    final sets = exercise == null || exercise < 0
        ? null
        : draft.exercises.elementAtOrNull(exercise)?.sets;
    if (exercise == null || sets == null) return null;
    final set = WorkoutMaps.whole(json['set']);
    if (set == null) {
      return json['set'] == null && sets.isEmpty
          ? (exercise: exercise, set: null)
          : null;
    }
    return set >= 0 && set < sets.length
        ? (exercise: exercise, set: set)
        : null;
  }

  /// The choices kept for [draft]; whatever is not a list of ids or a
  /// switch is left out. Never throws.
  static ProgressionChoices _progressionFromJson(Object? json, Workout draft) {
    if (json is! Map) return ProgressionChoices(workoutId: draft.id);
    Set<String> ids(Object? raw) => raw is List
        ? {
            for (final id in raw)
              if (id is String) id,
          }
        : const {};
    return ProgressionChoices(
      workoutId: draft.id,
      hidden: ids(json['hidden']),
      undone: ids(json['undone']),
      lockDismissed: json['lockDismissed'] == true,
    );
  }

  static const _maxEpochMs = 8640000000000000;

  static Map<String, Object?> _workoutToJson(Workout workout) => {
    'id': workout.id,
    'startedAt': workout.startedAt.millisecondsSinceEpoch,
    'finishedAt': ?workout.finishedAt?.millisecondsSinceEpoch,
    'programId': ?workout.programId,
    'dayIndex': ?workout.dayIndex,
    'name': workout.name,
    'note': ?workout.note,
    'exercises': [
      for (final exercise in workout.exercises)
        WorkoutMaps.exerciseToMap(exercise, withGoal: true),
    ],
  };

  /// Null for anything without an id, a start time and a name.
  static Workout? _workoutFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final startedAt = json['startedAt'];
    final finishedAt = json['finishedAt'];
    final name = json['name'];
    final exercises = json['exercises'];
    if (id is! String || startedAt is! int || name is! String) return null;
    final programId = json['programId'];
    final note = json['note'];
    return Workout(
      id: id,
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt),
      finishedAt: finishedAt is int
          ? DateTime.fromMillisecondsSinceEpoch(finishedAt)
          : null,
      programId: programId is String ? programId : null,
      dayIndex: WorkoutMaps.whole(json['dayIndex']),
      name: name,
      note: note is String ? note : null,
      exercises: [
        if (exercises is List)
          for (final exercise in exercises)
            ?WorkoutMaps.exerciseFromMap(exercise),
      ],
    );
  }
}
