import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/completed_days.dart';
import 'package:get_workout/features/workout/data/file_local_workout_store.dart';
import 'package:get_workout/features/workout/data/firestore_workout_repository.dart';
import 'package:get_workout/features/workout/data/workout_completed_days.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/domain/set_selection.dart';
import 'package:get_workout/features/workout/domain/progression_card.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';

import 'fixtures.dart';

void main() {
  final start = DateTime(2026, 11, 11, 18);
  final end = DateTime(2026, 11, 11, 19, 5);
  final full = Workout(
    id: 'w1',
    startedAt: start,
    finishedAt: end,
    programId: 'p1',
    dayIndex: 1,
    name: 'Legs',
    note: 'Felt strong',
    exercises: [
      WorkoutExercise(
        exerciseId: 'squat',
        name: 'Back Squat',
        loggingType: LoggingType.weightReps,
        mainMuscles: const [Muscle.quads, Muscle.glute],
        secondaryMuscles: const [Muscle.erector],
        group: 'A',
        note: 'Belt',
        sets: [
          lift(60, 5, type: SetType.warmup),
          const WorkoutSet(
            type: SetType.drop,
            weightKg: 100,
            reps: 6,
            toFailure: true,
            rir: 0,
            note: 'Grind',
            drops: [Drop(weightKg: 80, reps: 4)],
            done: true,
          ),
        ],
      ),
      exercise(
        'plank',
        [const WorkoutSet(durationS: 60, done: true)],
        type: LoggingType.duration,
        group: 'A',
      ),
    ],
  );

  group('FirestoreWorkoutRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirestoreWorkoutRepository repository;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = FirestoreWorkoutRepository(
        firestore,
        waitForPendingWrites: () async {},
      );
    });

    DocumentReference<Map<String, dynamic>> stats(String id) =>
        firestore.doc('users/u1/exerciseStats/$id');

    test('stores the workout and stats in one go', () async {
      final squat = applyWorkout(null, full, 'squat')!;
      final result = await repository.saveWorkout('u1', full, {'squat': squat});
      expect(result.isOk, isTrue);
      await pumpEventQueue();

      final doc = await firestore.doc('users/u1/workouts/w1').get();
      expect(doc.data()!['exerciseIds'], ['squat', 'plank']);
      expect(doc.data()!['startedAt'], Timestamp.fromDate(start));
      final sets = (doc.data()!['exercises'] as List).first['sets'] as List;
      expect(sets.first, {
        'type': 'warmup',
        'weightKg': 60.0,
        'reps': 5,
        'toFailure': false,
        'done': true,
      });
      expect(
        FirestoreWorkoutRepository.workoutFromMap('w1', doc.data()!),
        full,
      );
      expect(await repository.watchStats('u1', 'squat').first, squat);
      expect(await repository.watchStats('u1', 'plank').first, isNull);
    });

    test('stats round trip through their map', () {
      final stats = applyWorkout(null, full, 'squat')!;
      expect(
        FirestoreWorkoutRepository.statsFromMap(
          FirestoreWorkoutRepository.statsToMap(stats),
        ),
        stats,
      );
    });

    test('records keep their set; points their best set and name', () {
      final map = FirestoreWorkoutRepository.statsToMap(
        applyWorkout(null, full, 'squat')!,
      );
      final record = (map['records']! as Map)['heaviestWeight'] as Map;
      expect(record['set'], isA<Map<String, Object?>>());
      final point = (map['history']! as List).single as Map;
      expect(point['set'], isA<Map<String, Object?>>());
      expect(point['workoutName'], full.name);
    });

    test(
      'a point notes a Failed set, stored only then, absent reads as not',
      () {
        final failed = Workout(
          id: 'w2',
          startedAt: start,
          name: 'Hard',
          exercises: [
            exercise('squat', [lift(100, 5).copyWith(toFailure: true)]),
          ],
        );
        final stats = applyWorkout(null, failed, 'squat')!;
        expect(stats.history.single.failed, isTrue);
        final map = FirestoreWorkoutRepository.statsToMap(stats);
        expect(((map['history']! as List).single as Map)['failed'], isTrue);
        expect(FirestoreWorkoutRepository.statsFromMap(map), stats);

        final calm = Workout(
          id: 'w3',
          startedAt: start,
          name: 'Calm',
          exercises: [
            exercise('squat', [lift(100, 5)]),
          ],
        );
        final clean = FirestoreWorkoutRepository.statsToMap(
          applyWorkout(null, calm, 'squat')!,
        );
        expect(
          ((clean['history']! as List).single as Map).containsKey('failed'),
          isFalse,
        );
        expect(
          FirestoreWorkoutRepository.statsFromMap(clean)!.history.single.failed,
          isFalse,
        );
      },
    );

    test('stats stored before sets were kept read as outdated', () {
      final stats = FirestoreWorkoutRepository.statsFromMap({
        'records': {
          'mostReps': {
            'value': 12,
            'date': Timestamp.fromDate(start),
            'workoutId': 'w1',
          },
        },
        'history': [
          {'date': Timestamp.fromDate(start), 'workoutId': 'w1'},
        ],
      })!;
      expect(stats.records[RecordKind.mostReps]!.set, isNull);
      expect(stats.history.single.bestSet, isNull);
      expect(stats.history.single.workoutName, isNull);
      expect(stats.outdated, isTrue);
    });

    test('unreadable parts of stats are left out', () {
      final stats = FirestoreWorkoutRepository.statsFromMap({
        'records': {
          'heaviestWeight': {'value': 'heavy'},
          'mostReps': {
            'value': 12,
            'date': Timestamp.fromDate(start),
            'workoutId': 'w1',
          },
          'unknown': {'value': 1},
        },
        'last': 'yesterday',
        'history': [
          {'date': Timestamp.fromDate(end), 'workoutId': 'w2'},
          'point',
          {'date': Timestamp.fromDate(start), 'workoutId': 'w1', 'volumeKg': 5},
        ],
      })!;
      expect(stats.records, {
        RecordKind.mostReps: StatRecord(
          value: 12,
          date: start,
          workoutId: 'w1',
        ),
      });
      expect(stats.last, isNull);
      expect(stats.history.map((p) => p.workoutId), ['w1', 'w2']);
    });

    test('a workout without its times or name is unreadable', () {
      expect(
        FirestoreWorkoutRepository.workoutFromMap('w1', {'name': 'x'}),
        isNull,
      );
    });

    test('getStats returns known and missing stats', () async {
      await stats('squat').set(
        FirestoreWorkoutRepository.statsToMap(
          applyWorkout(null, full, 'squat')!,
        ),
      );
      final result = await repository.getStats('u1', ['squat', 'plank']);
      expect(result.valueOrNull, {
        'squat': (stats: applyWorkout(null, full, 'squat'), current: true),
        'plank': (stats: null, current: true),
      });
    });

    test('isStored says whether the server has the workout', () async {
      await repository.saveWorkout('u1', full, const {});
      await pumpEventQueue();
      expect((await repository.isStored('u1', 'w1')).valueOrNull, isTrue);
      expect((await repository.isStored('u1', 'w9')).valueOrNull, isFalse);
    });

    test(
      'an acknowledged workout deleted since still counts as stored',
      () async {
        await repository.saveWorkout('u1', full, const {});
        await pumpEventQueue();
        // Deleted on another device before the confirmation runs.
        await firestore.doc('users/u1/workouts/w1').delete();
        expect((await repository.isStored('u1', 'w1')).valueOrNull, isTrue);
      },
    );

    test('a refused workout is not stored', () async {
      final refusing = FakeFirebaseFirestore(
        securityRules: '''
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read: if true;
      allow write: if false;
    }
  }
}
''',
      );
      final repository = FirestoreWorkoutRepository(
        refusing,
        waitForPendingWrites: () async {},
      );
      await repository.saveWorkout('u1', full, const {});
      expect((await repository.isStored('u1', 'w1')).valueOrNull, isFalse);
    });

    test('after a restart the server\'s copy decides', () async {
      await repository.saveWorkout('u1', full, const {});
      await pumpEventQueue();
      final restarted = FirestoreWorkoutRepository(
        firestore,
        waitForPendingWrites: () async {},
      );
      expect((await restarted.isStored('u1', 'w1')).valueOrNull, isTrue);
      await firestore.doc('users/u1/workouts/w1').delete();
      expect((await restarted.isStored('u1', 'w1')).valueOrNull, isFalse);
    });

    test('a rebuild reads only once pending writes are answered', () async {
      final pending = Completer<void>();
      final repository = FirestoreWorkoutRepository(
        firestore,
        waitForPendingWrites: () => pending.future,
      );
      var done = false;
      final read = repository
          .workoutsWith('u1', 'squat')
          .whenComplete(() => done = true);
      await pumpEventQueue();
      expect(done, isFalse);
      // The edit lands before the read.
      await firestore
          .doc('users/u1/workouts/w1')
          .set(FirestoreWorkoutRepository.workoutToMap(full));
      pending.complete();
      expect((await read).valueOrNull!.workouts, [full]);
    });

    test('rebuild reads the exercise\'s workouts and replaces stats', () async {
      await repository.saveWorkout('u1', full, const {});
      await repository.saveWorkout(
        'u1',
        workout('w2', [
          exercise('bench', [lift(80, 5)]),
        ], finishedAt: end),
        const {},
      );
      await pumpEventQueue();
      final read = (await repository.workoutsWith('u1', 'squat')).valueOrNull!;
      expect(read.complete, isTrue);
      expect(read.workouts, [full]);

      final rebuilt = rebuildStats('squat', read.workouts);
      await repository.saveStats('u1', 'squat', rebuilt);
      await pumpEventQueue();
      expect(await repository.watchStats('u1', 'squat').first, rebuilt);
      await repository.saveStats('u1', 'squat', null);
      await pumpEventQueue();
      expect((await stats('squat').get()).exists, isFalse);
    });

    test('new workout ids differ', () {
      expect(
        repository.newWorkoutId('u1'),
        isNot(repository.newWorkoutId('u1')),
      );
    });
  });

  group('WorkoutCompletedDays', () {
    test('reports the program days of workouts in the range', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = FirestoreWorkoutRepository(firestore);
      Future<void> store(String id, DateTime at, {String? program, int? day}) =>
          repository.saveWorkout(
            'u1',
            workout(
              id,
              [
                exercise('squat', [lift(100, 5)]),
              ],
              startedAt: at,
              finishedAt: at,
              programId: program,
              dayIndex: day,
            ),
            const {},
          );
      await store('w1', DateTime(2026, 11, 9, 7), program: 'p1', day: 0);
      await store('w2', DateTime(2026, 11, 11, 23, 30), program: 'p1', day: 1);
      await store('w3', DateTime(2026, 11, 10), program: 'p2', day: 0);
      await store('w4', DateTime(2026, 11, 10));
      await store('w5', DateTime(2026, 11, 16), program: 'p1', day: 0);
      await pumpEventQueue();

      final days = await WorkoutCompletedDays(repository)
          .watch(
            'u1',
            'p1',
            from: CalendarDate(2026, 11, 9),
            to: CalendarDate(2026, 11, 15),
          )
          .first;
      expect(days, [
        CompletedDay(date: CalendarDate(2026, 11, 9), dayIndex: 0),
        CompletedDay(date: CalendarDate(2026, 11, 11), dayIndex: 1),
      ]);
    });
  });

  group('FileLocalWorkoutStore', () {
    late Directory directory;
    late FileLocalWorkoutStore store;
    final inProgress = Workout(
      id: 'w2',
      startedAt: start,
      programId: 'p1',
      dayIndex: 1,
      name: 'Legs',
      note: 'Felt strong',
      exercises: [
        full.exercises.first.copyWith(
          goal: () => item('squat', sets: 2, targetKg: 100),
          restS: () => 120,
          sets: [...full.exercises.first.sets, const WorkoutSet()],
        ),
        full.exercises.last,
      ],
    );
    final kept = LocalWorkouts(
      draft: inProgress,
      finished: [full],
      staleStats: const {'squat'},
    );

    File file(String name) => File('${directory.path}/$name');

    setUp(() {
      directory = Directory.systemTemp.createTempSync('workout_store');
      store = FileLocalWorkoutStore(
        () async => directory,
        clock: () => DateTime.fromMillisecondsSinceEpoch(42),
      );
    });

    tearDown(() => directory.deleteSync(recursive: true));

    test(
      'keeps drafts with goals and rests, finished workouts and stale ids',
      () async {
        expect((await store.save('u1', kept)).isOk, isTrue);
        expect((await store.load('u1')).valueOrNull, kept);
      },
    );

    test('keeps the refused workouts already logged; a file from before '
        'has none', () async {
      final withRefused = kept.copyWith(refused: const {'w2'});
      await store.save('u1', withRefused);
      expect((await store.load('u1')).valueOrNull, withRefused);

      await store.save('u1', kept);
      expect((await store.load('u1')).valueOrNull?.refused, isEmpty);
    });

    test('keeps the last set\'s time with the draft only', () async {
      final at = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final withTime = kept.copyWith(lastSetAt: () => at);
      await store.save('u1', withTime);
      expect((await store.load('u1')).valueOrNull, withTime);

      await store.save('u1', LocalWorkouts(lastSetAt: at, finished: [full]));
      expect(
        (await store.load('u1')).valueOrNull,
        LocalWorkouts(finished: [full]),
      );
    });

    group('the progression choices', () {
      test('are kept with the draft, which they belong to', () async {
        final choices = ProgressionChoices(
          workoutId: kept.draft!.id,
          hidden: const {'squat'},
          undone: const {'bench'},
          lockDismissed: true,
        );
        final withChoices = kept.copyWith(progression: choices);
        await store.save('u1', withChoices);
        expect((await store.load('u1')).valueOrNull, withChoices);
      });

      test(
        'go with a workout that ended, and none are written empty',
        () async {
          await store.save(
            'u1',
            LocalWorkouts(
              progression: const ProgressionChoices(
                workoutId: 'w1',
                lockDismissed: true,
              ),
              finished: [full],
            ),
          );
          expect(
            (await store.load('u1')).valueOrNull,
            LocalWorkouts(finished: [full]),
          );
          await store.save('u1', kept);
          final json = jsonDecode(file('workouts_u1.json').readAsStringSync());
          expect((json as Map).containsKey('progression'), isFalse);
        },
      );

      test('unreadable ones are left out, the workout kept', () async {
        await store.save('u1', kept);
        final path = file('workouts_u1.json');
        final json = jsonDecode(path.readAsStringSync()) as Map;
        path.writeAsStringSync(
          jsonEncode({
            ...json,
            'progression': {
              'hidden': ['squat', 4, null],
              'undone': 'bench',
              'lockDismissed': 'yes',
            },
          }),
        );
        final loaded = (await store.load('u1')).valueOrNull!;
        expect(loaded.draft, kept.draft);
        expect(
          loaded.progression,
          ProgressionChoices(
            workoutId: kept.draft!.id,
            hidden: const {'squat'},
          ),
        );
      });
    });

    group('the pick', () {
      /// What is picked after loading the kept file with [picked] as its
      /// pick.
      Future<SetSelection?> loadWithPick(Object? picked) async {
        await store.save('u1', kept);
        final path = file('workouts_u1.json');
        final json = jsonDecode(path.readAsStringSync()) as Map;
        path.writeAsStringSync(jsonEncode({...json, 'picked': picked}));
        return (await store.load('u1')).valueOrNull?.picked;
      }

      test('is kept with the draft only', () async {
        final withPick = kept.copyWith(picked: () => (exercise: 1, set: 0));
        await store.save('u1', withPick);
        expect((await store.load('u1')).valueOrNull, withPick);

        await store.save(
          'u1',
          LocalWorkouts(picked: (exercise: 0, set: 0), finished: [full]),
        );
        expect(
          (await store.load('u1')).valueOrNull,
          LocalWorkouts(finished: [full]),
        );
      });

      test('one not in the draft is forgotten, the workout kept', () async {
        // The draft has two exercises; the squat has three sets.
        for (final picked in [
          {'exercise': -1, 'set': 0},
          {'exercise': 2, 'set': 0},
          {'exercise': 0, 'set': 3},
          {'exercise': 0, 'set': -1},
          // No set of an exercise that has sets.
          {'exercise': 0},
          {'exercise': 'squat', 'set': 0},
          'picked',
        ]) {
          expect(await loadWithPick(picked), isNull, reason: '$picked');
        }
        expect(await loadWithPick({'exercise': 0, 'set': 2}), (
          exercise: 0,
          set: 2,
        ));
      });
    });

    group('the rest', () {
      // The store's clock reads 42 ms.
      final endsAt = DateTime.fromMillisecondsSinceEpoch(42 + 90000);

      /// What loads after the kept file's rest is replaced by [rest].
      Future<LocalWorkouts?> loadWithRest(Object? rest) async {
        await store.save('u1', kept);
        final path = file('workouts_u1.json');
        final json = jsonDecode(path.readAsStringSync()) as Map;
        path.writeAsStringSync(jsonEncode({...json, 'rest': rest}));
        return (await store.load('u1')).valueOrNull;
      }

      test('is kept with the draft, with or without its set', () async {
        for (final rest in [
          Rest(endsAt: endsAt, after: (exercise: 1, set: 0)),
          Rest(endsAt: endsAt),
        ]) {
          final withRest = kept.copyWith(rest: () => rest);
          await store.save('u1', withRest);
          expect((await store.load('u1')).valueOrNull, withRest);
        }
      });

      test('is never kept without a draft', () async {
        await store.save(
          'u1',
          LocalWorkouts(
            rest: Rest(endsAt: endsAt),
            finished: [full],
          ),
        );
        expect(
          (await store.load('u1')).valueOrNull,
          LocalWorkouts(finished: [full]),
        );
      });

      test('a file without one, as older versions wrote it, reads', () async {
        await store.save('u1', kept);
        final json = jsonDecode(file('workouts_u1.json').readAsStringSync());
        expect((json as Map).containsKey('rest'), isFalse);
        expect((await store.load('u1')).valueOrNull?.rest, isNull);
      });

      test('a malformed one is dropped, the workout kept', () async {
        for (final rest in [
          {'endsAt': 'soon'},
          {'endsAt': 9e15},
          {'endsAt': 9007199254740991},
          {'endsAt': -9007199254740991},
          'rest',
        ]) {
          expect(await loadWithRest(rest), kept, reason: '$rest');
        }
      });

      test('one ending beyond the cap is dropped', () async {
        final tooLate = 42 + maxRestAhead.inMilliseconds + 1;
        expect(await loadWithRest({'endsAt': tooLate}), kept);
        final atCap = 42 + maxRestAhead.inMilliseconds;
        expect(
          (await loadWithRest({'endsAt': atCap}))?.rest,
          Rest(endsAt: DateTime.fromMillisecondsSinceEpoch(atCap)),
        );
      });

      test('a set that is not in the draft is forgotten', () async {
        // The draft has two exercises; the squat has three sets.
        for (final (exercise, set) in [
          (-1, 0),
          (0, -1),
          (2, 0),
          (0, 3),
          (1.5, 0),
        ]) {
          expect(
            (await loadWithRest({
              'endsAt': endsAt.millisecondsSinceEpoch,
              'exercise': exercise,
              'set': set,
            }))?.rest,
            Rest(endsAt: endsAt),
            reason: '($exercise, $set)',
          );
        }
      });
    });

    group('the stopwatch', () {
      // The store's clock reads 42 ms; the draft's third set is to do.
      final begun = DateTime.fromMillisecondsSinceEpoch(42 - 20000);
      // The plank's second set is to do.
      final timed = kept.copyWith(
        draft: () => inProgress.copyWith(
          exercises: [
            inProgress.exercises.first,
            inProgress.exercises.last.copyWith(
              sets: [...inProgress.exercises.last.sets, const WorkoutSet()],
            ),
          ],
        ),
      );
      final running = SetStopwatch(
        exerciseId: 'plank',
        set: (exercise: 1, set: 1),
        begunAt: begun,
        goalS: 60,
      );

      /// What loads after the timed file's stopwatch is replaced by [json].
      Future<LocalWorkouts?> loadWith(Object? json) async {
        await store.save('u1', timed);
        final path = file('workouts_u1.json');
        final content = jsonDecode(path.readAsStringSync()) as Map;
        path.writeAsStringSync(jsonEncode({...content, 'stopwatch': json}));
        return (await store.load('u1')).valueOrNull;
      }

      Map<String, Object?> written(SetStopwatch stopwatch) {
        final json = FileLocalWorkoutStore.toJson(
          'u1',
          timed.copyWith(stopwatch: () => stopwatch),
        );
        return {...(json['stopwatch']! as Map<String, Object?>)};
      }

      test('is timed with the draft, running, paused or on its left', () async {
        final left = SetStopwatch(
          exerciseId: 'plank',
          set: (exercise: 1, set: 1),
          begunAt: begun,
          unilateral: true,
          side: StopwatchSide.left,
          rightS: 31,
          pausedAt: begun.add(const Duration(seconds: 12)),
          pausedFor: const Duration(milliseconds: 2500),
        );
        for (final stopwatch in [running, running.pause(begun), left]) {
          final withStopwatch = timed.copyWith(stopwatch: () => stopwatch);
          await store.save('u1', withStopwatch);
          expect((await store.load('u1')).valueOrNull, withStopwatch);
        }
      });

      test('is never timed without a draft', () async {
        await store.save(
          'u1',
          LocalWorkouts(stopwatch: running, finished: [full]),
        );
        expect(
          (await store.load('u1')).valueOrNull,
          LocalWorkouts(finished: [full]),
        );
      });

      test('a file without one, as older versions wrote it, reads', () async {
        await store.save('u1', timed);
        final json = jsonDecode(file('workouts_u1.json').readAsStringSync());
        expect((json as Map).containsKey('stopwatch'), isFalse);
        expect((await store.load('u1')).valueOrNull?.stopwatch, isNull);
      });

      test('a malformed one is dropped, the workout timed', () async {
        final good = written(running);
        for (final json in [
          'stopwatch',
          {...good, 'begunAt': 'now'},
          {...good, 'begunAt': 9007199254740991},
          {...good, 'side': 'middle'},
          {...good, 'unilateral': 'yes'},
          {...good, 'pausedForMs': -1},
          {...good, 'pausedAt': 'soon'},
          {...good}..remove('set'),
        ]) {
          expect(await loadWith(json), timed, reason: '$json');
        }
      });

      test('one that cannot be believed is dropped', () async {
        final good = written(running);
        final ms = begun.millisecondsSinceEpoch;
        for (final json in [
          {...good, 'exerciseId': 'bench'},
          {...good, 'exercise': 0, 'set': 2},
          {...good, 'pausedAt': ms - 1},
          {...good, 'pausedAt': 42 + 1},
          {...good, 'rightS': -1},
          {...good, 'rightS': 86401},
          {...good, 'side': 'left', 'unilateral': true},
          {...good, 'side': 'left', 'unilateral': false, 'rightS': 5},
        ]) {
          expect(await loadWith(json), timed, reason: '$json');
        }
        expect(
          (await loadWith({...good, 'pausedAt': ms}))?.stopwatch?.isPaused,
          isTrue,
        );
      });

      test('one for a set that is done or not there is dropped', () async {
        final good = written(running);
        for (final (exercise, set) in [
          (0, 0),
          (0, 3),
          (2, 0),
          (1, 0),
          (-1, 0),
        ]) {
          expect(
            await loadWith({...good, 'exercise': exercise, 'set': set}),
            timed,
            reason: '($exercise, $set)',
          );
        }
      });

      test(
        'one begun in the future is dropped, a very long one kept to cap',
        () async {
          final good = written(running);
          expect(await loadWith({...good, 'begunAt': 42 + 61000}), timed);
          expect(
            (await loadWith({...good, 'begunAt': 42 - 90000000}))?.stopwatch
                ?.elapsed(DateTime.fromMillisecondsSinceEpoch(42)),
            const Duration(seconds: 86400),
          );
          expect(
            (await loadWith({...good, 'begunAt': 42 + 30000}))?.stopwatch,
            isNotNull,
          );
        },
      );
    });

    test('nothing kept reads as empty', () async {
      expect((await store.load('u1')).valueOrNull, const LocalWorkouts());
    });

    test('each user only ever gets their own', () async {
      await store.save('u1', kept);
      expect((await store.load('u2')).valueOrNull, const LocalWorkouts());
      // A file renamed to another user's still belongs to its writer: it is
      // set aside, not shown.
      file('workouts_u1.json').renameSync('${directory.path}/workouts_u2.json');
      expect((await store.load('u2')).failureOrNull, isA<UnknownFailure>());
      expect(file('workouts_u2.json.unreadable-42').existsSync(), isTrue);
    });

    test('the latest of quick saves wins', () async {
      final later = kept.copyWith(draft: () => null);
      await Future.wait([store.save('u1', kept), store.save('u1', later)]);
      expect((await store.load('u1')).valueOrNull, later);
      expect(directory.listSync().map((e) => e.uri.pathSegments.last), [
        'workouts_u1.json',
      ]);
    });

    test('a damaged file is set aside, never overwritten', () async {
      file('workouts_u1.json').writeAsStringSync('{"uid": "u1", "id"');
      expect((await store.load('u1')).failureOrNull, isA<UnknownFailure>());
      expect(
        file('workouts_u1.json.unreadable-42').readAsStringSync(),
        '{"uid": "u1", "id"',
      );
      await store.save('u1', const LocalWorkouts());
      expect((await store.load('u1')).valueOrNull, const LocalWorkouts());
    });

    test('an unknown version is set aside too', () async {
      file('workouts_u1.json').writeAsStringSync(
        '{"version": 99, "uid": "u1", "finished": [], "staleStats": []}',
      );
      expect((await store.load('u1')).failureOrNull, isA<UnknownFailure>());
      expect(file('workouts_u1.json.unreadable-42').existsSync(), isTrue);
    });

    test('a read that fails otherwise is set aside as well', () async {
      final unreadable = file('workouts_u1.json')..writeAsStringSync('{}');
      // Not a format problem: the file cannot be opened at all.
      Process.runSync('chmod', ['000', unreadable.path]);
      if (_isRoot) {
        markTestSkipped('root reads files without permission');
        return;
      }
      final result = await store.load('u1');
      expect(result.failureOrNull, isA<UnknownFailure>());
      expect(file('workouts_u1.json.unreadable-42').existsSync(), isTrue);
      expect((await store.save('u1', kept)).isOk, isTrue);
      expect((await store.load('u1')).valueOrNull, kept);
    });

    test('removing a user deletes their files only', () async {
      await store.save('u1', kept);
      await store.save('u12', kept);
      file('workouts_u1.json.unreadable-7').writeAsStringSync('{}');
      // A save still waiting is dropped, not written after the removal.
      unawaited(store.save('u1', kept));

      expect((await store.remove('u1')).isOk, isTrue);

      expect(directory.listSync().map((e) => e.uri.pathSegments.last), [
        'workouts_u12.json',
      ]);
      expect((await store.load('u1')).valueOrNull, const LocalWorkouts());
    });

    test('removing a user with nothing kept succeeds', () async {
      directory.deleteSync(recursive: true);
      expect((await store.remove('u1')).isOk, isTrue);
      directory.createSync();
    });
  });
}

/// Root ignores file permissions, so a permission test cannot fail a read.
final _isRoot = (Process.runSync('id', ['-u']).stdout as String).trim() == '0';
