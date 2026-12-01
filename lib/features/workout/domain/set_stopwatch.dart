import 'package:forge_core/forge_core.dart';

import 'workout.dart';

/// The wait between Start and the first count.
const stopwatchLeadIn = Duration(seconds: 3);

/// The wait between the two sides of a one-sided exercise.
const stopwatchSwitch = Duration(seconds: 5);

/// A side of a one-sided (unilateral) exercise, done right first.
enum StopwatchSide { right, left }

/// Where a stopwatch is at a moment.
enum StopwatchPhase {
  /// Counting down to the count: the lead-in or the switch of sides.
  leadIn,
  running,
  paused,
}

/// What stopping a stopwatch leaves: the stopwatch that goes on (the left
/// side after the right one), and the seconds to log, each null for none.
typedef StopwatchStop = ({SetStopwatch? next, int? loggedS});

/// The stopwatch timing a duration set of the workout in progress, kept
/// with it on the device. Like the rest it is defined by device-clock
/// times, never by counting, so it survives minimizing, backgrounding and
/// restarting the app.
///
/// A side begins at [begunAt] with a wait ([stopwatchLeadIn] for the first
/// side, [stopwatchSwitch] for the left one), then counts up. Pausing
/// freezes the wait as well; [pausedFor] is what earlier pauses took.
class SetStopwatch extends Equatable {
  const SetStopwatch({
    required this.set,
    required this.begunAt,
    this.unilateral = false,
    this.side = StopwatchSide.right,
    this.rightS,
    this.pausedAt,
    this.pausedFor = Duration.zero,
    this.goalS,
  });

  final SetRef set;

  /// When the current side's wait began.
  final DateTime begunAt;

  /// Right side, switch, left side; the shorter of the two is logged.
  final bool unilateral;
  final StopwatchSide side;

  /// The seconds of the right side, once it is done.
  final int? rightS;

  /// Set while paused.
  final DateTime? pausedAt;
  final Duration pausedFor;

  /// The program's duration for the set, signalled when reached.
  final int? goalS;

  Duration get _wait =>
      side == StopwatchSide.right ? stopwatchLeadIn : stopwatchSwitch;

  bool get isPaused => pausedAt != null;

  Duration _into(DateTime now) =>
      (pausedAt ?? now).difference(begunAt) - pausedFor;

  StopwatchPhase phaseAt(DateTime now) {
    if (isPaused) return StopwatchPhase.paused;
    return _into(now) < _wait ? StopwatchPhase.leadIn : StopwatchPhase.running;
  }

  /// What is left of the wait; zero once it is over.
  Duration waitLeft(DateTime now) {
    final left = _wait - _into(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// The time counted on the current side; zero during the wait.
  Duration elapsed(DateTime now) {
    final counted = _into(now) - _wait;
    return counted.isNegative ? Duration.zero : counted;
  }

  /// The moment [elapsed] counts from while it runs: the system counts
  /// from it. In the future during the wait.
  DateTime get countsFrom => begunAt.add(_wait + pausedFor);

  /// While paused, [elapsed] as the time counted from [countsFrom]: below
  /// zero during the wait.
  Duration get frozen => _into(pausedAt!) - _wait;

  /// When the goal is reached on the current side, while it counts; null
  /// with no goal or while paused.
  DateTime? get goalAt {
    final goal = goalS;
    return goal == null || isPaused
        ? null
        : countsFrom.add(Duration(seconds: goal));
  }

  SetStopwatch pause(DateTime now) => isPaused
      ? this
      : SetStopwatch(
          set: set,
          begunAt: begunAt,
          unilateral: unilateral,
          side: side,
          rightS: rightS,
          pausedAt: now,
          pausedFor: pausedFor,
          goalS: goalS,
        );

  SetStopwatch resume(DateTime now) {
    final since = pausedAt;
    if (since == null) return this;
    return SetStopwatch(
      set: set,
      begunAt: begunAt,
      unilateral: unilateral,
      side: side,
      rightS: rightS,
      pausedFor: pausedFor + now.difference(since),
      goalS: goalS,
    );
  }

  /// Stop pressed at [now]. During a wait, or with less than a second
  /// counted, nothing is kept: no time to log. The right side of a
  /// one-sided exercise goes on to the left one; the left side logs the
  /// shorter of the two.
  StopwatchStop stop(DateTime now) {
    final seconds = elapsed(now).inSeconds;
    if (seconds < 1) return (next: null, loggedS: null);
    final capped = seconds > WorkoutLimits.maxDurationS
        ? WorkoutLimits.maxDurationS
        : seconds;
    final right = rightS;
    if (unilateral && side == StopwatchSide.right) {
      return (
        next: SetStopwatch(
          set: set,
          begunAt: now,
          unilateral: true,
          side: StopwatchSide.left,
          rightS: capped,
          goalS: goalS,
        ),
        loggedS: null,
      );
    }
    return (
      next: null,
      loggedS: right != null && right < capped ? right : capped,
    );
  }

  /// This stopwatch once an edit made [after]: ended when the edit
  /// [movesSets] (its set may now be elsewhere), or its set is gone or
  /// done.
  SetStopwatch? followEdit(Workout after, {required bool movesSets}) {
    if (movesSets) return null;
    final target = after.exercises
        .elementAtOrNull(set.exercise)
        ?.sets
        .elementAtOrNull(set.set);
    return target != null && !target.done ? this : null;
  }

  @override
  List<Object?> get props => [
    set,
    begunAt,
    unilateral,
    side,
    rightS,
    pausedAt,
    pausedFor,
    goalS,
  ];
}
