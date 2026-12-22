import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/workout/domain/set_selection.dart';
import 'package:get_workout/features/workout/domain/workout.dart';

import 'fixtures.dart';

void main() {
  WorkoutSet todo() => lift(60, 8, done: false);
  WorkoutSet warmup({bool done = false}) =>
      lift(40, 10, type: SetType.warmup, done: done);

  group('resolveSelection', () {
    test('follows the next set to do until something is picked', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), todo()]),
        exercise('bench', [todo()]),
      ]);
      expect(resolveSelection(w, null), (exercise: 0, set: 1));
      expect(resolveSelection(w, (exercise: 1, set: 0)), (exercise: 1, set: 0));
    });

    test('a pick that no longer points into the workout is dropped', () {
      final w = workout('w', [
        exercise('squat', [todo()]),
      ]);
      expect(resolveSelection(w, (exercise: 0, set: 3)), (exercise: 0, set: 0));
      expect(resolveSelection(w, (exercise: 2, set: 0)), (exercise: 0, set: 0));
      // An exercise with sets always has one selected.
      expect(resolveSelection(w, (exercise: 0, set: null)), (
        exercise: 0,
        set: 0,
      ));
    });

    test('with every set done, the first exercise\'s last set', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), lift(100, 5)]),
        exercise('bench', [lift(60, 8)]),
      ]);
      expect(resolveSelection(w, null), (exercise: 0, set: 1));
    });

    test('an exercise without sets opens with none selected', () {
      final w = workout('w', [exercise('squat', [])]);
      expect(resolveSelection(w, null), (exercise: 0, set: null));
      expect(resolveSelection(w, (exercise: 0, set: null)), (
        exercise: 0,
        set: null,
      ));
    });

    test('nothing without a workout or exercises', () {
      expect(resolveSelection(null, null), isNull);
      expect(resolveSelection(workout('w', []), null), isNull);
    });
  });

  test('opening an exercise selects its first undone set, else its last', () {
    final w = workout('w', [
      exercise('squat', [lift(100, 5), todo(), todo()]),
      exercise('bench', [lift(60, 8), lift(60, 8)]),
    ]);
    expect(openedExercise(w, 0), (exercise: 0, set: 1));
    expect(openedExercise(w, 1), (exercise: 1, set: 1));
  });

  group('after a tick', () {
    test('the next set of the exercise, then the next exercise', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5), todo()]),
        exercise('bench', [todo()]),
      ]);
      expect(selectionAfterTick(w, (exercise: 0, set: 0)), (
        exercise: 0,
        set: 1,
      ));
      final squatDone = workout('w', [
        exercise('squat', [lift(100, 5), lift(100, 5)]),
        exercise('bench', [todo()]),
      ]);
      expect(selectionAfterTick(squatDone, (exercise: 0, set: 1)), (
        exercise: 1,
        set: 0,
      ));
    });

    test('a skipped set earlier comes back once the end is reached', () {
      final w = workout('w', [
        exercise('squat', [todo(), lift(100, 5)]),
        exercise('bench', [lift(60, 8)]),
      ]);
      expect(selectionAfterTick(w, (exercise: 1, set: 0)), (
        exercise: 0,
        set: 0,
      ));
    });

    test('a superset goes round by round, warm-ups first', () {
      final w = workout('w', [
        exercise('squat', [
          warmup(done: true),
          lift(100, 5),
          todo(),
        ], group: 'A'),
        exercise('row', [todo(), todo()], group: 'A'),
      ]);
      // A1 round 1 done: B round 1.
      expect(selectionAfterTick(w, (exercise: 0, set: 1)), (
        exercise: 1,
        set: 0,
      ));
      final round1 = workout('w', [
        exercise('squat', [
          warmup(done: true),
          lift(100, 5),
          todo(),
        ], group: 'A'),
        exercise('row', [lift(50, 10), todo()], group: 'A'),
      ]);
      // Round 1 complete: round 2 starts with the first exercise.
      expect(selectionAfterTick(round1, (exercise: 1, set: 0)), (
        exercise: 0,
        set: 2,
      ));
    });

    test('the last set of the workout stays selected', () {
      final w = workout('w', [
        exercise('squat', [lift(100, 5)]),
      ]);
      expect(selectionAfterTick(w, (exercise: 0, set: 0)), (
        exercise: 0,
        set: 0,
      ));
    });
  });

  group('after moving a set', () {
    const moved = (exercise: 0, set: 3);

    test('the moved set is followed', () {
      expect(selectionAfterSetMoved((exercise: 0, set: 3), moved, 1), (
        exercise: 0,
        set: 1,
      ));
    });

    test('sets it passes shift, others stay', () {
      expect(selectionAfterSetMoved((exercise: 0, set: 1), moved, 1), (
        exercise: 0,
        set: 2,
      ));
      expect(selectionAfterSetMoved((exercise: 0, set: 0), moved, 1), (
        exercise: 0,
        set: 0,
      ));
      expect(selectionAfterSetMoved((exercise: 0, set: 4), moved, 1), (
        exercise: 0,
        set: 4,
      ));
      expect(
        selectionAfterSetMoved((exercise: 0, set: 2), (exercise: 0, set: 0), 2),
        (exercise: 0, set: 1),
      );
    });

    test('another exercise or no set is left alone', () {
      expect(selectionAfterSetMoved((exercise: 1, set: 1), moved, 0), (
        exercise: 1,
        set: 1,
      ));
      expect(selectionAfterSetMoved((exercise: 0, set: null), moved, 0), (
        exercise: 0,
        set: null,
      ));
      expect(selectionAfterSetMoved(null, moved, 0), isNull);
    });
  });

  group('after removing a set', () {
    final after = workout('w', [
      exercise('squat', [todo(), todo()]),
      exercise('bench', [todo()]),
    ]);
    const removed = (exercise: 0, set: 1);

    test('a later set of the exercise moves up, others stay', () {
      expect(selectionAfterSetRemoved(after, (exercise: 0, set: 2), removed), (
        exercise: 0,
        set: 1,
      ));
      expect(selectionAfterSetRemoved(after, (exercise: 0, set: 0), removed), (
        exercise: 0,
        set: 0,
      ));
      expect(selectionAfterSetRemoved(after, (exercise: 1, set: 0), removed), (
        exercise: 1,
        set: 0,
      ));
    });

    test('the removed one gives way to the next, else the one before', () {
      expect(selectionAfterSetRemoved(after, (exercise: 0, set: 1), removed), (
        exercise: 0,
        set: 1,
      ));
      expect(
        selectionAfterSetRemoved(
          after,
          (exercise: 0, set: 2),
          (exercise: 0, set: 2),
        ),
        (exercise: 0, set: 1),
      );
    });

    test('the last set leaves the exercise open without one', () {
      final emptied = workout('w', [exercise('squat', [])]);
      expect(
        selectionAfterSetRemoved(
          emptied,
          (exercise: 0, set: 0),
          (exercise: 0, set: 0),
        ),
        (exercise: 0, set: null),
      );
    });
  });

  test(
    'after removing an exercise, later ones move up; its own is dropped',
    () {
      expect(selectionAfterExerciseRemoved((exercise: 2, set: 1), 1), (
        exercise: 1,
        set: 1,
      ));
      expect(selectionAfterExerciseRemoved((exercise: 0, set: 1), 1), (
        exercise: 0,
        set: 1,
      ));
      expect(selectionAfterExerciseRemoved((exercise: 1, set: 1), 1), isNull);
    },
  );

  test('after a move, the selection follows its exercise and group', () {
    final before = [
      exercise('squat', []),
      exercise('bench', [], group: 'A'),
      exercise('row', [], group: 'A'),
      exercise('plank', []),
    ];
    // Plank to the top: everything else moves down.
    expect(selectionAfterExerciseMoved(before, (exercise: 2, set: 1), 3, 0), (
      exercise: 3,
      set: 1,
    ));
    // Squat down onto the group: the whole group moves up past it.
    expect(selectionAfterExerciseMoved(before, (exercise: 0, set: 0), 0, 1), (
      exercise: 2,
      set: 0,
    ));
    expect(selectionAfterExerciseMoved(before, (exercise: 1, set: 0), 0, 1), (
      exercise: 0,
      set: 0,
    ));
    // Within the group, only the exercise moves.
    expect(selectionAfterExerciseMoved(before, (exercise: 2, set: 0), 2, 1), (
      exercise: 1,
      set: 0,
    ));
  });

  group('after adding exercises', () {
    final added = exercise('bench', [todo()]);

    test('the first added opens when nothing was left to do', () {
      final before = workout('w', [
        exercise('squat', [lift(100, 5)]),
      ]);
      final after = workout('w', [...before.exercises, added, added]);
      expect(
        selectionAfterExercisesAdded(before, after, (exercise: 0, set: 0)),
        (exercise: 1, set: 0),
      );
    });

    test('the selection stays while sets are left to do', () {
      final before = workout('w', [
        exercise('squat', [todo()]),
      ]);
      final after = workout('w', [...before.exercises, added]);
      expect(
        selectionAfterExercisesAdded(before, after, (exercise: 0, set: 0)),
        (exercise: 0, set: 0),
      );
    });
  });

  group('effort', () {
    final w = workout('w', [
      exercise('squat', [
        lift(40, 8, type: SetType.warmup),
        lift(100, 5),
        lift(100, 5, done: false),
      ]),
    ]);

    test('asked of the last working set once all of them are done', () {
      final done = workout('w', [
        exercise('squat', [
          lift(40, 8, type: SetType.warmup, done: false),
          lift(100, 5),
          lift(100, 5),
        ]),
        exercise('bench', [lift(40, 8, type: SetType.warmup)]),
      ]);
      expect(questionSet(done, const [0], 0), (exercise: 0, set: 2));
      expect(questionSet(done, const [], 0), isNull);
      expect(questionSet(done, const [1], 1), isNull);
      expect(questionSet(done, const [5], 5), isNull);
      expect(questionSet(w, const [0], 0), isNull);
    });

    group('is asked once an edit', () {
      WorkoutExercise lifts(
        String id,
        List<bool> done, {
        String? group,
        int? rir,
      }) => exercise(id, [
        for (final d in done) lift(60, 5, done: d).copyWith(rir: () => rir),
      ], group: group);
      ({List<int> asking, bool renewed}) asked(
        List<WorkoutExercise> before,
        List<WorkoutExercise> after, {
        List<int> asking = const [],
        MovedTo? movedTo,
      }) => effortAsked(
        workout('w', before),
        workout('w', after),
        asking,
        movedTo: movedTo,
      );

      test('finished all of a group, those with working sets', () {
        final warmup = exercise('plank', [
          lift(40, 8, type: SetType.warmup),
        ], group: 'A');
        List<WorkoutExercise> group(bool squat, bool bench) => [
          lifts('squat', [squat], group: 'A'),
          warmup,
          lifts('bench', [true, bench], group: 'A'),
          lifts('row', [false]),
        ];
        final open = asked(group(false, false), group(true, false));
        expect(open.asking, isEmpty);
        expect(open.renewed, isFalse);
        expect(asked(group(true, false), group(true, true)).asking, [0, 2]);
      });

      test('took the last undone set away', () {
        final after = asked(
          [
            lifts('squat', [true, false]),
          ],
          [
            lifts('squat', [true]),
          ],
        );
        expect(after.asking, [0]);
        expect(after.renewed, true);
        // Nothing was done, or nothing was to do.
        expect(
          asked(
            [
              lifts('squat', [false]),
              lifts('bench', [true, true]),
            ],
            [
              exercise('squat', const []),
              lifts('bench', [true]),
            ],
          ).renewed,
          isFalse,
        );
      });

      test('not when it finishes again what is rated, while a question is '
          'open', () {
        List<WorkoutExercise> squat(bool done, {int? benchRir}) => [
          lifts('squat', [done], rir: 2),
          lifts('bench', [true], rir: benchRir),
        ];
        final open = asked(squat(false), squat(true), asking: const [1]);
        expect(open.asking, [1]);
        expect(open.renewed, false);
        final answered = asked(
          squat(false, benchRir: 1),
          squat(true, benchRir: 1),
          asking: const [1],
        );
        expect(answered.asking, [0]);
        expect(answered.renewed, true);
      });

      test('and follows its exercise', () {
        final list = [
          lifts('squat', [false]),
          lifts('bench', [true]),
          lifts('bench', [true]),
        ];
        expect(
          asked(
            list,
            list.sublist(1),
            asking: const [1],
            movedTo: (i) => exerciseAfterRemoval(i, 0),
          ).asking,
          [0],
        );
        expect(
          asked(
            list,
            [list[0], list[2]],
            asking: const [1],
            movedTo: (i) => exerciseAfterRemoval(i, 1),
          ).asking,
          isEmpty,
        );
        expect(
          asked(
            list,
            [list[1], list[2], list[0]],
            asking: const [2],
            movedTo: (i) => exerciseAfterMove(list, i, 0, 2),
          ).asking,
          [1],
        );
      });
    });

    test('the effort row is the selected set when it is done', () {
      expect(effortRowSet(w, (exercise: 0, set: 1)), (exercise: 0, set: 1));
      expect(effortRowSet(w, (exercise: 0, set: 2)), isNull);
      expect(effortRowSet(w, (exercise: 0, set: 0)), isNull);
      expect(effortRowSet(w, (exercise: 0, set: null)), isNull);
    });
  });
}
