import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

import 'fixtures.dart';

void main() {
  const settings = RestTimerSettings(defaultS: 75);
  final exerciseRest = {'squat': 150, 'bench': 120};
  int? exerciseRestS(String id) => exerciseRest[id];

  WorkoutSet open() => const WorkoutSet();
  WorkoutExercise withGoal(WorkoutExercise exercise, int restS) =>
      exercise.copyWith(goal: () => item(exercise.exerciseId, restS: restS));

  Duration? rest(Workout w, SetRef ref, {RestTimerSettings? using}) =>
      restAfterTick(
        w,
        ref,
        settings: using ?? settings,
        exerciseRestS: exerciseRestS,
      );

  group('restAfterTick', () {
    test('the program rest comes first', () {
      final w = workout('w', [
        withGoal(exercise('squat', [lift(100, 5), open()]), 180),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), const Duration(seconds: 180));
    });

    test('the rest chosen in the workout comes before the program\'s', () {
      final w = workout('w', [
        withGoal(
          exercise('squat', [lift(100, 5), open()]),
          180,
        ).copyWith(restS: () => 120),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), const Duration(seconds: 120));
    });

    test('a group rests its last exercise\'s rest', () {
      final exercises = [
        exercise('squat', [lift(100, 5), open()], group: 'A'),
        exercise('bench', [lift(80, 8)], group: 'A'),
      ];
      expect(restSource(exercises, 0), 1);
      expect(
        groupRestS(exercises, 0, defaultS: 75, exerciseRestS: exerciseRestS),
        120,
      );
    });

    test('without a program rest, the exercise default', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), open()]),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), const Duration(seconds: 150));
    });

    test('without either, the settings default', () {
      final w = workout('w', [
        exercise('custom_1', [lift(20, 10), open()]),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), const Duration(seconds: 75));
    });

    test('a program rest of 0 means none', () {
      final w = workout('w', [
        withGoal(exercise('squat', [lift(100, 5), open()]), 0),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), isNull);
    });

    test('none while the timer is off', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), open()]),
      ]);
      expect(
        rest(w, (
          exercise: 0,
          set: 0,
        ), using: settings.copyWith(enabled: false)),
        isNull,
      );
    });

    test('a warm-up starts none, a drop set one', () {
      final w = workout('w', [
        exercise('squat', [
          lift(60, 5, type: SetType.warmup),
          lift(100, 8, type: SetType.drop, drops: const [Drop(weightKg: 80)]),
          open(),
        ]),
      ]);
      expect(rest(w, (exercise: 0, set: 0)), isNull);
      expect(rest(w, (exercise: 0, set: 1)), const Duration(seconds: 150));
    });

    test('the workout\'s last set starts none; the last of an exercise '
        'still does', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), lift(100, 5)]),
        exercise('bench', [open()]),
      ]);
      expect(rest(w, (exercise: 0, set: 1)), const Duration(seconds: 150));
      final done = workout('w', [
        exercise('squat', [lift(100, 5), lift(100, 5)]),
        exercise('bench', [lift(60, 8)]),
      ]);
      expect(rest(done, (exercise: 1, set: 0)), isNull);
      // Ticked last, though an earlier set was the one left.
      expect(rest(done, (exercise: 0, set: 0)), isNull);
    });

    test('none for a set that does not exist', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), open()]),
      ]);
      expect(rest(w, (exercise: 0, set: 3)), isNull);
      expect(rest(w, (exercise: 2, set: 0)), isNull);
    });

    group('in a superset or circuit', () {
      final w = workout('w', [
        exercise('row', [open()]),
        withGoal(exercise('bench', [open(), open(), open()], group: 'A'), 60),
        withGoal(exercise('fly', [open(), open()], group: 'A'), 45),
        exercise('squat', [open()]),
      ]);

      test('only the round\'s last item starts a rest', () {
        expect(rest(w, (exercise: 1, set: 0)), isNull);
        expect(rest(w, (exercise: 2, set: 0)), const Duration(seconds: 45));
      });

      test('a round the last item has no set for ends earlier', () {
        expect(rest(w, (exercise: 1, set: 2)), const Duration(seconds: 45));
      });

      test('the group\'s last exercise gives the rest', () {
        final circuit = workout('w', [
          exercise('squat', [open()], group: 'A'),
          exercise('bench', [open()], group: 'A'),
          exercise('custom_1', [open()], group: 'A'),
        ]);
        expect(
          rest(circuit, (exercise: 2, set: 0)),
          const Duration(seconds: 75),
        );
      });

      test('exercises outside the group rest on their own', () {
        expect(rest(w, (exercise: 0, set: 0)), const Duration(seconds: 75));
        expect(rest(w, (exercise: 3, set: 0)), const Duration(seconds: 150));
      });
    });
  });

  group('nextSet', () {
    test('goes set after set, then to the next exercise', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), open()]),
        exercise('bench', [open()]),
      ]);
      expect(nextSet(w, (exercise: 0, set: 0)), (exercise: 0, set: 1));
      expect(nextSet(w, (exercise: 0, set: 1)), (exercise: 1, set: 0));
    });

    test('goes round by round in a group', () {
      final w = workout('w', [
        exercise('bench', [lift(60, 8), open(), open()], group: 'A'),
        exercise('fly', [lift(10, 12), open()], group: 'A'),
        exercise('squat', [open()]),
      ]);
      expect(nextSet(w, (exercise: 1, set: 0)), (exercise: 0, set: 1));
      expect(nextSet(w, (exercise: 0, set: 1)), (exercise: 1, set: 1));
      expect(nextSet(w, (exercise: 1, set: 1)), (exercise: 0, set: 2));
      expect(nextSet(w, (exercise: 0, set: 2)), (exercise: 2, set: 0));
    });

    test('skips done sets and comes back to ones left behind', () {
      final w = workout('w', [
        exercise('squat', [open(), lift(100, 5)]),
        exercise('bench', [lift(60, 8)]),
      ]);
      expect(nextSet(w, (exercise: 1, set: 0)), (exercise: 0, set: 0));
    });

    test('without a set to start from, the first one not done', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), open()]),
      ]);
      expect(nextSet(w, null), (exercise: 0, set: 1));
    });

    test('null when every set is done', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5)]),
      ]);
      expect(nextSet(w, (exercise: 0, set: 0)), isNull);
    });
  });

  group('warm-ups in a group', () {
    // A = [W, 1, 2, 3], B = [1, 2, 3]: A's warm-up shifts no round.
    WorkoutSet warmup() => const WorkoutSet(type: SetType.warmup);
    final w = workout('w', [
      exercise('bench', [warmup(), open(), open(), open()], group: 'A'),
      withGoal(exercise('fly', [open(), open(), open()], group: 'A'), 45),
    ]);

    test('rounds count working sets', () {
      expect(rest(w, (exercise: 0, set: 0)), isNull);
      expect(rest(w, (exercise: 0, set: 1)), isNull);
      expect(rest(w, (exercise: 1, set: 0)), const Duration(seconds: 45));
      expect(rest(w, (exercise: 0, set: 3)), isNull);
      expect(rest(w, (exercise: 1, set: 2)), const Duration(seconds: 45));
    });

    test('a group has as many rounds as its most working sets', () {
      expect(groupRounds(w.exercises, 0), 3);
      expect(groupRounds(w.exercises, 1), 3);
      final uneven = workout('u', [
        exercise('bench', [open(), open()], group: 'A'),
        exercise('fly', [open(), open(), open(), open()], group: 'A'),
        exercise('dip', [open()], group: 'A'),
        exercise('squat', [warmup(), open()]),
      ]);
      expect(groupRounds(uneven.exercises, 2), 4);
      expect(groupRounds(uneven.exercises, 3), 1);
    });

    test(
      'a round\'s set skips the warm-ups, none once an exercise ran out',
      () {
        expect(workingSet(w.exercises[0], 0), 1);
        expect(workingSet(w.exercises[1], 0), 0);
        expect(workingSet(w.exercises[1], 3), isNull);
      },
    );

    test('the next set follows the same rounds, warm-ups first', () {
      expect(nextSet(w, null), (exercise: 0, set: 0));
      expect(nextSet(w, (exercise: 0, set: 0)), (exercise: 0, set: 1));
      expect(nextSet(w, (exercise: 0, set: 1)), (exercise: 1, set: 0));
      expect(nextSet(w, (exercise: 1, set: 0)), (exercise: 0, set: 2));
      expect(nextSet(w, (exercise: 0, set: 3)), (exercise: 1, set: 2));
    });
  });

  group('edits', () {
    final before = workout('w', [
      exercise('squat', [lift(100, 5), open()]),
      exercise('bench', [open()]),
    ]);
    Workout edited(List<WorkoutExercise> exercises) => workout('w', exercises);
    final end = DateTime(2026, 11, 11, 18, 2);
    final rest = Rest(endsAt: end, after: (exercise: 0, set: 0));

    test('newlyDone finds the ticked set', () {
      final after = edited([
        exercise('squat', [lift(100, 5), lift(100, 5)]),
        exercise('bench', [open()]),
      ]);
      expect(newlyDone(before, after), (exercise: 0, set: 1));
      expect(newlyDone(after, before), isNull);
    });

    test('newlyDone ignores edits that change the shape', () {
      final after = edited([
        exercise('bench', [lift(60, 8)]),
        exercise('squat', [lift(100, 5), open()]),
      ]);
      expect(newlyDone(before, after), isNull);
    });

    test('newlyDone ignores a set made a warm-up, which moves the others', () {
      final after = edited([
        exercise('squat', [
          const WorkoutSet(type: SetType.warmup),
          lift(100, 5),
        ]),
        exercise('bench', [open()]),
      ]);
      expect(sameShape(before, after), isFalse);
      expect(newlyDone(before, after), isNull);
    });

    test('the rest ends when its set is unticked', () {
      final after = edited([
        exercise('squat', [open(), open()]),
        exercise('bench', [open()]),
      ]);
      expect(rest.followEdit(after, movesSets: false), isNull);
    });

    test('the rest goes on through other edits', () {
      final after = edited([
        exercise('squat', [lift(100, 5), open(), open()]),
        exercise('bench', [open()]),
        exercise('row', [open()]),
      ]);
      expect(rest.followEdit(after, movesSets: false), rest);
    });

    test('an edit that moves sets forgets the set', () {
      expect(rest.followEdit(before, movesSets: true), Rest(endsAt: end));
    });

    test('an empty workout has no rest, even an unlinked one', () {
      final empty = edited(const []);
      expect(empty.isEmpty, isTrue);
      expect(before.isEmpty, isFalse);
      expect(rest.followEdit(empty, movesSets: true), isNull);
      expect(Rest(endsAt: end).followEdit(empty, movesSets: false), isNull);
    });
  });

  group('Rest', () {
    final end = DateTime(2026, 11, 11, 18, 2);
    final rest = Rest(endsAt: end, after: (exercise: 1, set: 2));

    test('runs until its end', () {
      expect(rest.runsAt(end.subtract(const Duration(seconds: 1))), isTrue);
      expect(rest.runsAt(end), isFalse);
    });

    test('+15 s moves the end and keeps the set', () {
      final now = end.subtract(const Duration(minutes: 1));
      expect(
        rest.extendedAt(now),
        Rest(endsAt: end.add(const Duration(seconds: 15)), after: rest.after),
      );
    });

    test('+15 s never goes past the cap', () {
      final now = end.subtract(maxRestAhead);
      expect(rest.extendedAt(now).endsAt, end);
    });

    test('an end further ahead than the cap does not run', () {
      final now = end
          .subtract(maxRestAhead)
          .subtract(const Duration(seconds: 1));
      expect(rest.runsAt(now), isFalse);
    });

    test('-15 s moves the end and keeps the set, ending it when less is '
        'left', () {
      final now = end.subtract(const Duration(minutes: 1));
      expect(
        rest.shortenedAt(now),
        Rest(
          endsAt: end.subtract(const Duration(seconds: 15)),
          after: rest.after,
        ),
      );
      expect(rest.shortenedAt(end.subtract(restExtension)), isNull);
    });

    test('detached forgets the set', () {
      expect(rest.detached(), Rest(endsAt: end));
    });
  });
}
