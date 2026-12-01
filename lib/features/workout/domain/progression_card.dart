import 'package:forge_core/forge_core.dart';

import '../../programs/domain/program.dart';
import '../../settings/domain/user_settings.dart';
import 'progression.dart';
import 'progression_step.dart';
import 'set_logging.dart';
import 'workout.dart';

/// An exercise's target of today with the step that goes with it.
class ProgressionOffer extends Equatable {
  const ProgressionOffer({
    required this.target,
    required this.step,
    required this.automatic,
  });

  final ProgressionTarget target;

  /// The step in use, and the one Automatic would give if the user has
  /// picked another.
  final ProgressionStep step;
  final ProgressionStep automatic;

  @override
  List<Object?> get props => [target, step, automatic];
}

/// What the user did about progression in one workout, which goes with the
/// workout and is forgotten with it.
class ProgressionChoices extends Equatable {
  const ProgressionChoices({
    this.workoutId,
    this.hidden = const {},
    this.undone = const {},
    this.lockDismissed = false,
  });

  final String? workoutId;

  /// Exercises whose target the user used or sent away (Not today).
  final Set<String> hidden;

  /// Exercises whose auto-filled targets the user took back (Undo).
  final Set<String> undone;

  /// The free user's "Today's target is ready" card was closed for every
  /// exercise.
  final bool lockDismissed;

  bool get isNotEmpty =>
      hidden.isNotEmpty || undone.isNotEmpty || lockDismissed;

  ProgressionChoices withHidden(String exerciseId) => ProgressionChoices(
    workoutId: workoutId,
    hidden: {...hidden, exerciseId},
    undone: undone,
    lockDismissed: lockDismissed,
  );

  ProgressionChoices withUndone(String exerciseId) => ProgressionChoices(
    workoutId: workoutId,
    hidden: hidden,
    undone: {...undone, exerciseId},
    lockDismissed: lockDismissed,
  );

  ProgressionChoices withLockDismissed() => ProgressionChoices(
    workoutId: workoutId,
    hidden: hidden,
    undone: undone,
    lockDismissed: true,
  );

  /// Without [workoutId], which only tells whose choices they are.
  @override
  List<Object?> get props => [hidden, undone, lockDismissed];
}

/// What the card of an exercise shows.
enum ProgressionCardKind {
  /// Today's target with Use and Not today.
  suggest,

  /// The target was filled in; Undo takes it back.
  autofilled,

  /// A free user's "Today's target is ready".
  locked,
}

typedef ProgressionCard = ({ProgressionCardKind kind, ProgressionOffer offer});

extension ProgressionReasonUse on ProgressionReason {
  /// The target asks for more than last time.
  bool get raises => switch (this) {
    ProgressionReason.stepUp ||
    ProgressionReason.addRep ||
    ProgressionReason.addTime ||
    ProgressionReason.addBodyweightRep => true,
    _ => false,
  };

  /// Whether the target tells anything the last time's values do not.
  bool get isNews => this != ProgressionReason.repeatLast;
}

/// Whether [exercise]'s [offer] fills its sets by itself: auto-fill is on
/// for a user who has Premium or whose status is not known yet ([premium]
/// null: unknown never locks), and was not undone.
bool autoFills({
  required ProgressionMode mode,
  required bool? premium,
  required String exerciseId,
  required ProgressionOffer? offer,
  required ProgressionChoices choices,
}) =>
    mode == ProgressionMode.autofill &&
    premium != false &&
    offer != null &&
    !choices.undone.contains(exerciseId);

/// The card [exercise] shows, null for none: only while it has a working
/// set to do. A free user ([premium] false) gets the locked card unless it
/// was closed; Premium and unknown get the suggestion until used or sent
/// away, or with auto-fill the note that offers Undo when the targets
/// changed something.
ProgressionCard? progressionCardOf({
  required ProgressionMode mode,
  required bool? premium,
  required WorkoutExercise exercise,
  required ProgressionOffer? offer,
  required ProgressionChoices choices,
}) {
  if (offer == null || mode == ProgressionMode.off) return null;
  if (!exercise.sets.any((set) => !set.isWarmup && !set.done)) return null;
  final reason = offer.target.reason;
  if (premium == false) {
    return choices.lockDismissed || !reason.isNews
        ? null
        : (kind: ProgressionCardKind.locked, offer: offer);
  }
  if (mode == ProgressionMode.autofill) {
    return autoFills(
              mode: mode,
              premium: premium,
              exerciseId: exercise.exerciseId,
              offer: offer,
              choices: choices,
            ) &&
            (reason.raises || reason == ProgressionReason.deload)
        ? (kind: ProgressionCardKind.autofilled, offer: offer)
        : null;
  }
  return choices.hidden.contains(exercise.exerciseId) || !reason.isNews
      ? null
      : (kind: ProgressionCardKind.suggest, offer: offer);
}

/// [exercise] with its working sets not done yet taking [target]'s values
/// by position among the non-warm-up sets; sets past the target's and drop
/// sets are left alone.
WorkoutExercise withTarget(WorkoutExercise exercise, ProgressionTarget target) {
  var position = 0;
  return exercise.copyWith(
    sets: [
      for (final set in exercise.sets)
        if (set.isWarmup)
          set
        else
          _filled(set, target.sets.elementAtOrNull(position++), exercise),
    ],
  );
}

WorkoutSet _filled(
  WorkoutSet set,
  SetValues? values,
  WorkoutExercise exercise,
) {
  if (values == null || set.done || set.type == SetType.drop) return set;
  return set.copyWith(
    weightKg: () => exercise.loggingType.logsWeight
        ? values.weightKg ?? set.weightKg
        : set.weightKg,
    reps: () => values.reps ?? set.reps,
    durationS: () => values.durationS ?? set.durationS,
  );
}

/// [target]'s sets as the working sets last time would have been, so they
/// stand in for them as the suggestion of an auto-filled exercise.
List<WorkoutSet> targetSets(ProgressionTarget target) => [
  for (final values in target.sets)
    WorkoutSet(
      weightKg: values.weightKg,
      reps: values.reps,
      durationS: values.durationS,
    ),
];
