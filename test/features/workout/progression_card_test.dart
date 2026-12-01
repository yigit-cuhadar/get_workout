import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/progression.dart';
import 'package:get_workout/features/workout/domain/progression_card.dart';
import 'package:get_workout/features/workout/domain/progression_step.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

import 'fixtures.dart';

void main() {
  ProgressionOffer offer(ProgressionReason reason) => ProgressionOffer(
    target: ProgressionTarget(
      sets: const [(weightKg: 82.5, reps: 6, durationS: null)],
      reason: reason,
    ),
    step: (kg: 2.5, source: StepSource.equipment),
    automatic: (kg: 2.5, source: StepSource.equipment),
  );

  final todo = exercise('squat', [lift(80, 8), lift(80, 8, done: false)]);
  final finished = exercise('squat', [lift(80, 8)]);
  const none = ProgressionChoices(workoutId: 'w');

  ProgressionCardKind? kind({
    ProgressionMode mode = ProgressionMode.suggest,
    bool? premium = true,
    WorkoutExercise? exercise,
    ProgressionReason reason = ProgressionReason.stepUp,
    ProgressionChoices choices = none,
  }) => progressionCardOf(
    mode: mode,
    premium: premium,
    exercise: exercise ?? todo,
    offer: offer(reason),
    choices: choices,
  )?.kind;

  group('the card', () {
    test('suggests for Premium, and while it is unknown', () {
      expect(kind(), ProgressionCardKind.suggest);
      expect(kind(premium: null), ProgressionCardKind.suggest);
    });

    test('is locked for a free user in either mode, never when off', () {
      expect(kind(premium: false), ProgressionCardKind.locked);
      expect(
        kind(premium: false, mode: ProgressionMode.autofill),
        ProgressionCardKind.locked,
      );
      expect(kind(premium: false, mode: ProgressionMode.off), isNull);
      expect(kind(mode: ProgressionMode.off), isNull);
    });

    test('goes once the exercise has no working set to do', () {
      expect(kind(exercise: finished), isNull);
      expect(kind(exercise: finished, premium: false), isNull);
      final warmupOnly = exercise('squat', [
        lift(40, 8, type: SetType.warmup, done: false),
        lift(80, 8),
      ]);
      expect(kind(exercise: warmupOnly), isNull);
    });

    test('goes when used or sent away, and when the free card was closed', () {
      expect(kind(choices: none.withHidden('squat')), isNull);
      expect(kind(choices: none.withHidden('bench')), isNotNull);
      expect(kind(premium: false, choices: none.withLockDismissed()), isNull);
    });

    test('says nothing where it only repeats last time', () {
      expect(kind(reason: ProgressionReason.repeatLast), isNull);
      expect(
        kind(reason: ProgressionReason.repeatLast, premium: false),
        isNull,
      );
    });

    test('with auto-fill is the note, only where targets changed', () {
      for (final reason in [
        ProgressionReason.stepUp,
        ProgressionReason.addRep,
        ProgressionReason.addTime,
        ProgressionReason.addBodyweightRep,
        ProgressionReason.deload,
      ]) {
        expect(
          kind(mode: ProgressionMode.autofill, reason: reason),
          ProgressionCardKind.autofilled,
        );
      }
      for (final reason in [
        ProgressionReason.hold,
        ProgressionReason.heldAtLimit,
        ProgressionReason.repeatLast,
      ]) {
        expect(kind(mode: ProgressionMode.autofill, reason: reason), isNull);
      }
    });

    test('with auto-fill goes when undone', () {
      expect(
        kind(mode: ProgressionMode.autofill, choices: none.withUndone('squat')),
        isNull,
      );
    });
  });

  group('auto-fill', () {
    bool fills({
      ProgressionMode mode = ProgressionMode.autofill,
      bool? premium = true,
      ProgressionChoices choices = none,
      bool hasOffer = true,
    }) => autoFills(
      mode: mode,
      premium: premium,
      exerciseId: 'squat',
      offer: hasOffer ? offer(ProgressionReason.stepUp) : null,
      choices: choices,
    );

    test('needs the mode, Premium or unknown, an offer, and not Undo', () {
      expect(fills(), isTrue);
      expect(fills(premium: null), isTrue);
      expect(fills(premium: false), isFalse);
      expect(fills(mode: ProgressionMode.suggest), isFalse);
      expect(fills(mode: ProgressionMode.off), isFalse);
      expect(fills(hasOffer: false), isFalse);
      expect(fills(choices: none.withUndone('squat')), isFalse);
      expect(fills(choices: none.withHidden('squat')), isTrue);
    });
  });

  group('taking the target', () {
    const target = ProgressionTarget(
      sets: [
        (weightKg: 85, reps: 6, durationS: null),
        (weightKg: 85, reps: 6, durationS: null),
      ],
      reason: ProgressionReason.stepUp,
    );

    test('fills the working sets not done by position', () {
      final filled = withTarget(
        exercise('squat', [
          lift(40, 8, type: SetType.warmup, done: false),
          lift(80, 8),
          const WorkoutSet(),
          const WorkoutSet(),
        ]),
        target,
      );
      expect([for (final s in filled.sets) s.weightKg], [40, 80, 85, null]);
      expect([for (final s in filled.sets) s.reps], [8, 8, 6, null]);
    });

    test('leaves drop sets alone', () {
      final filled = withTarget(
        exercise('squat', [const WorkoutSet(type: SetType.drop)]),
        target,
      );
      expect(filled.sets.single.weightKg, isNull);
    });

    test('puts the target\'s sets in the place of last time\'s', () {
      expect([for (final s in targetSets(target)) s.weightKg], [85, 85]);
    });
  });

  test('choices of one workout stay apart', () {
    final choices = none.withHidden('a').withUndone('b').withLockDismissed();
    expect(choices.hidden, {'a'});
    expect(choices.undone, {'b'});
    expect(choices.lockDismissed, isTrue);
    expect(choices.workoutId, 'w');
  });
}
