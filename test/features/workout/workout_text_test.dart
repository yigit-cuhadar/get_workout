import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/presentation/program_text.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/effort.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/set_logging.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_lock_screen.dart';
import 'package:get_workout/features/workout/presentation/workout_text.dart';
import 'package:get_workout/l10n/app_localizations.dart';

import 'fixtures.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() => initializeDateFormatting('en'));

  group('a timed set\'s texts', () {
    final plank = exercise(
      'plank',
      [const WorkoutSet(), const WorkoutSet(), const WorkoutSet()],
      type: LoggingType.duration,
    ).copyWith(goal: () => item('plank', durationS: 60));
    final session = workout('w', [plank]);
    final begun = DateTime(2026, 12, 1);

    test('say the set and its goal on the lock screen', () {
      final texts = l10n.stopwatchTexts(
        session,
        SetStopwatch(
          exerciseId: 'plank',
          set: (exercise: 0, set: 1),
          begunAt: begun,
        ),
      );
      expect(texts.exercise, 'plank');
      expect(texts.line, 'Set 2 of 3 · goal 60 s');
    });

    test('name the side of a one-sided exercise', () {
      final right = SetStopwatch(
        exerciseId: 'plank',
        set: (exercise: 0, set: 1),
        begunAt: begun,
        unilateral: true,
      );
      expect(
        l10n.stopwatchTexts(session, right).line,
        'Set 2 of 3 · Right side · goal 60 s',
      );
      expect(
        l10n
            .stopwatchTexts(
              session,
              right.stop(begun.add(const Duration(seconds: 9))).next!,
            )
            .line,
        'Set 2 of 3 · Left side · goal 60 s',
      );
    });

    test('leave the goal out without one, and tell the goal reached', () {
      final free = workout('w', [plank.copyWith(goal: () => null)]);
      final texts = l10n.stopwatchTexts(
        free,
        SetStopwatch(
          exerciseId: 'plank',
          set: (exercise: 0, set: 0),
          begunAt: begun,
        ),
      );
      expect(texts.line, 'Set 1 of 3');
      expect(texts.goalTitle, 'Goal reached');
      expect(texts.goalBody, 'plank · set 1 of 3');
    });
  });

  test('durations under a minute do not read as 0 min', () {
    expect(l10n.durationMinutes(const Duration(seconds: 24)), '< 1 min');
    expect(l10n.durationMinutes(const Duration(seconds: 89)), '1 min');
    expect(l10n.durationMinutes(const Duration(minutes: 52)), '52 min');
  });

  test('an hour or more reads in hours and minutes', () {
    expect(l10n.durationHours(const Duration(minutes: 59)), '59 min');
    expect(l10n.durationHours(const Duration(minutes: 72)), '1 h 12 min');
    expect(l10n.durationHours(const Duration(minutes: 120)), '2 h');
  });

  test('225 lb typed and stored in kg shows 225 again', () {
    final kg = WeightUnit.lb.toKg(225);
    expect(l10n.weightField(kg, WeightUnit.lb), '225');
    expect(l10n.weightField(WeightUnit.lb.toKg(102.5), WeightUnit.lb), '102.5');
  });

  test('last time keeps what a bodyweight exercise\'s weight means', () {
    const kg = WeightUnit.kg;
    final set = lift(20, 8);
    expect(l10n.setWithUnitText(set, LoggingType.weightReps, kg), '20 kg × 8');
    expect(
      l10n.setWithUnitText(set, LoggingType.weightedBodyweight, kg),
      '+20 kg × 8',
    );
    expect(
      l10n.setWithUnitText(set, LoggingType.assistedBodyweight, kg),
      '20 kg assist × 8',
    );
    expect(
      l10n.setWithUnitText(lift(0, 8), LoggingType.weightedBodyweight, kg),
      '8',
    );
  });

  test('effort shows on the chosen scale, failed on every one', () {
    const hard = WorkoutSet(rir: 1);
    expect(l10n.effortText(hard, EffortScale.byFeel), 'Hard');
    expect(l10n.effortText(hard, EffortScale.rir), 'RIR 1');
    expect(l10n.effortText(hard, EffortScale.rpe), 'RPE 9');
    const failed = WorkoutSet(rir: 2, toFailure: true);
    for (final scale in EffortScale.values) {
      expect(l10n.effortText(failed, scale), 'Failed');
    }
    expect(l10n.effortText(const WorkoutSet(), EffortScale.rir), isNull);
  });

  group('a stored workout\'s set table', () {
    const kg = WeightUnit.kg;

    test('has the columns of the exercise\'s logging type', () {
      expect(l10n.setColumns(LoggingType.weightReps, kg), [
        'Set',
        'kg',
        'Reps',
        'Effort',
      ]);
      expect(l10n.setColumns(LoggingType.assistedBodyweight, WeightUnit.lb), [
        'Set',
        '−lb',
        'Reps',
        'Effort',
      ]);
      expect(l10n.setColumns(LoggingType.duration, kg), [
        'Set',
        'Time',
        'Effort',
      ]);
      expect(l10n.setColumns(LoggingType.weightDuration, kg), [
        'Set',
        'kg',
        'Time',
        'Effort',
      ]);
    });

    test('every row, a drop row too, fills every column', () {
      for (final type in LoggingType.values) {
        final columns = l10n.setColumns(type, kg).length;
        expect(
          l10n.setValues(const WorkoutSet(), type, kg).length + 2,
          columns,
        );
        // Drop rows are built from a set of the drop's weight and reps.
        expect(
          l10n
                  .setValues(const WorkoutSet(weightKg: 20, reps: 6), type, kg)
                  .length +
              2,
          columns,
        );
      }
    });

    test('fills one value per column, leaving out a missing weight', () {
      expect(l10n.setValues(lift(60, 8), LoggingType.weightReps, kg), [
        '60',
        '8',
      ]);
      expect(l10n.setValues(lift(0, 8), LoggingType.weightedBodyweight, kg), [
        '',
        '8',
      ]);
      expect(
        l10n.setValues(
          const WorkoutSet(weightKg: 20, durationS: 45),
          LoggingType.weightDuration,
          kg,
        ),
        ['20', '45 s'],
      );
      expect(l10n.setValues(const WorkoutSet(), LoggingType.duration, kg), [
        '',
      ]);
    });
  });

  group('sets as the set column numbers them', () {
    final bench = exercise('Bench Press', [
      lift(40, 10, type: SetType.warmup),
      lift(80, 8),
      lift(80, 8, type: SetType.drop),
      lift(80, 8, done: false),
    ]);

    test('labels count working sets and mark warm-ups and drops', () {
      expect(
        [for (var i = 0; i < 4; i++) l10n.setLabel(bench, i)],
        ['W', '1', '2D', '3'],
      );
    });

    test('the marks are the English initials in Turkish too', () {
      final tr = lookupAppLocalizations(const Locale('tr'));
      expect(
        [for (var i = 0; i < 4; i++) tr.setLabel(bench, i)],
        ['W', '1', '2D', '3'],
      );
    });

    test('the set to do now names its kind and counts its own kind', () {
      expect(l10n.setToDo(bench, 3), 'Bench Press · set 3 of 3');
      expect(l10n.setToDo(bench, 2), 'Bench Press · Drop set 2 of 3');
      expect(l10n.setToDo(bench, 0), 'Bench Press · Warm-up');
      final warmed = bench.copyWith(
        sets: [
          lift(20, 8, type: SetType.warmup),
          ...bench.sets,
        ],
      );
      expect(l10n.setToDo(warmed, 1), 'Bench Press · Warm-up 2 of 2');
    });

    test('the lock screen shows the set to do now in parts', () {
      const none = (weightKg: null, reps: null, durationS: null);
      final w = workout('w', [
        exercise('Squat', [lift(100, 5)]),
        bench,
      ]);
      expect(
        l10n.lockScreenSet(
          w,
          (exercise: 1, set: 3),
          (weightKg: 90, reps: 6, durationS: null),
          WeightUnit.kg,
        ),
        const LockScreenSet(
          exercise: 'Bench Press',
          position: 'Exercise 2 of 2',
          // Entered values before the suggestion.
          line: 'Set 3 of 3 · 80 kg × 8',
          done: [true, true, true, false],
        ),
      );
      final empty = workout('w', [
        exercise('Bench Press', [
          const WorkoutSet(type: SetType.warmup),
          const WorkoutSet(type: SetType.warmup),
          const WorkoutSet(type: SetType.drop),
        ]),
      ]);
      expect(
        l10n
            .lockScreenSet(
              empty,
              (exercise: 0, set: 1),
              (weightKg: 40, reps: 10, durationS: null),
              WeightUnit.lb,
            )
            .line,
        'Warm-up 2 of 2 · 88 lb × 10',
      );
      expect(
        l10n.lockScreenSet(empty, (exercise: 0, set: 2), none, WeightUnit.kg),
        const LockScreenSet(
          exercise: 'Bench Press',
          position: 'Exercise 1 of 1',
          line: 'Drop set 1 of 1',
          done: [false, false, false],
        ),
      );
    });

    test('with every set done the lock screen says to finish', () {
      final w = workout('w', [
        exercise('Squat', [lift(100, 5)]),
        bench,
      ]);
      expect(
        l10n.lockScreenFinished(w),
        const LockScreenSet(
          exercise: 'All sets done',
          position: 'Exercise 2 of 2',
          line: 'Finish in the app',
          done: [],
        ),
      );
    });

    test('the effort question and row name the set', () {
      final w = workout('w', [
        bench,
        exercise('Squat', [lift(100, 5)]),
      ]);
      const selected = (exercise: 0, set: 3);
      expect(
        l10n.effortAskTitle(EffortScale.byFeel, bench, 1),
        'How hard was set 1?',
      );
      expect(l10n.effortAskTitle(EffortScale.rpe, bench, 2), 'RPE');
      expect(l10n.effortAskTitle(EffortScale.rir, bench, 1), 'RIR');
      expect(
        l10n.effortAskValues(w, (exercise: 0, set: 1), selected, WeightUnit.kg),
        '80 kg × 8',
      );
      expect(
        l10n.effortAskValues(w, (exercise: 1, set: 0), selected, WeightUnit.kg),
        'Squat · 100 kg × 5',
      );
      expect(
        l10n.effortRowQuestion(EffortScale.rir, bench, 1),
        'Set 1 · how many more reps could you have done?',
      );
      expect(
        l10n.effortDoneValues(
          w,
          (exercise: 0, set: 1),
          selected,
          WeightUnit.kg,
        ),
        'Set 1 done · 80 kg × 8',
      );
      expect(
        l10n.effortDoneValues(
          w,
          (exercise: 1, set: 0),
          selected,
          WeightUnit.kg,
        ),
        'Squat · Set 1 done · 100 kg × 5',
      );
      expect(l10n.effortQuestionText(EffortScale.rpe), 'RPE');
    });

    test('progress counts working sets only', () {
      expect(l10n.exerciseProgress(bench), 'Bench Press · 2/3');
    });

    test('after a rest the next set is named as the set to do', () {
      expect(l10n.restNextText(bench, 0), 'Next: Bench Press · Warm-up');
      expect(
        l10n.restNextText(bench, 2),
        'Next: Bench Press · Drop set 2 of 3',
      );
    });
  });

  test('each effort step says what it means on its scale', () {
    expect(
      [
        for (final step in EffortScale.rir.steps)
          l10n.effortStepMeaning(step, EffortScale.rir),
      ],
      [
        '5 or more reps left',
        '4 reps left',
        '3 reps left',
        '2 reps left',
        '1 rep left',
        'No reps left',
        "Couldn't finish the last rep",
      ],
    );
    expect(
      [
        for (final step in EffortScale.byFeel.steps)
          l10n.effortStepMeaning(step, EffortScale.byFeel),
      ],
      [
        '4 or more reps left',
        '2–3 reps left',
        '1 rep left',
        'No reps left',
        "Couldn't finish the last rep",
      ],
    );
  });

  test('RPE goes from 6 or less to 10, each with the reps left', () {
    const rpe = EffortScale.rpe;
    expect(
      [
        for (final step in rpe.steps)
          (l10n.effortStepLabel(step, rpe), l10n.effortStepMeaning(step, rpe)),
      ],
      [
        ('RPE 6 or less', '4 or more reps left'),
        ('RPE 7', '3 reps left'),
        ('RPE 8', '2 reps left'),
        ('RPE 9', '1 rep left'),
        ('RPE 10', 'No reps left'),
        ('Failed', "Couldn't finish the last rep"),
      ],
    );
    // An older set with 5 left reads as the easiest step.
    expect(l10n.effortText(const WorkoutSet(rir: 5), rpe), 'RPE 6 or less');
  });

  test('answer rows say what each step means in short', () {
    expect(
      [
        for (final step in EffortScale.byFeel.steps)
          l10n.effortStepShortMeaning(step, EffortScale.byFeel),
      ],
      [
        '4+ reps left',
        '2–3 reps left',
        '1 rep left',
        'No reps left',
        'last rep missed',
      ],
    );
    expect(
      l10n.effortStepShortMeaning(EffortScale.rir.steps.first, EffortScale.rir),
      '5+ reps left',
    );
  });

  group('the workout screen', () {
    final w = workout('w', [
      exercise('Bench Press', [lift(80, 8), lift(80, 8, done: false)]),
      exercise('Squat', [lift(100, 5, done: false)]),
    ]);

    test('the header\'s place is the exercise among all, capitalised', () {
      expect(
        l10n.workoutHeaderPlace(w, (exercise: 1, set: 0)),
        'Exercise 2 of 2',
      );
      expect(
        lookupAppLocalizations(const Locale('tr'))
            .workoutHeaderPlace(w, (exercise: 0, set: 0)),
        'Egzersiz 1/2',
      );
      expect(
        lookupAppLocalizations(const Locale('ja'))
            .workoutHeaderPlace(w, (exercise: 0, set: 0)),
        '種目 1/2',
      );
      expect(
        lookupAppLocalizations(const Locale('de'))
            .workoutHeaderPlace(w, (exercise: 0, set: 0)),
        'Übung 1 von 2',
      );
    });

    test('the header has no place while no set is left or none selected', () {
      final done = workout('w', [
        exercise('Bench Press', [lift(80, 8)]),
      ]);
      expect(l10n.workoutHeaderPlace(done, (exercise: 0, set: 0)), isNull);
      expect(l10n.workoutHeaderPlace(w, null), isNull);
    });

    test('a program day goes by its day name where space is tight', () {
      const program = Program(
        id: 'p1',
        name: 'Upper/Lower 4-Day',
        days: [ProgramDay(name: 'Lower 1', items: [])],
      );
      final day = Workout(
        id: 'w',
        startedAt: DateTime(2026, 11, 13),
        programId: 'p1',
        dayIndex: 0,
        name: 'Upper/Lower 4-Day · Lower 1',
      );
      expect(l10n.workoutShortName(day, [program]), 'Lower 1');
      expect(l10n.workoutShortName(day, const []), day.name);
    });

    test('last time shows the best working set', () {
      final last = LastSession(
        date: DateTime(2026, 11, 6),
        workoutId: 'w0',
        sets: [
          lift(40, 8, type: SetType.warmup),
          lift(80, 8),
          lift(82.5, 6),
          lift(82.5, 5),
        ],
      );
      expect(
        l10n.lastSessionText(last, LoggingType.weightReps, WeightUnit.kg),
        'Last time: Fri, Nov 6 · 82.5 kg × 6',
      );
    });

    test('the rest names the next set, or its exercise when it changes', () {
      const values = (weightKg: 82.5, reps: 8, durationS: null);
      const kg = WeightUnit.kg;
      expect(
        l10n.restPanelNextText(
          w,
          (exercise: 0, set: 1),
          (exercise: 0, set: 0),
          values,
          kg,
        ),
        'next: set 2 · 82.5 × 8',
      );
      expect(
        l10n.restPanelNextText(
          w,
          (exercise: 1, set: 0),
          (exercise: 0, set: 1),
          (weightKg: null, reps: null, durationS: null),
          kg,
        ),
        'next: Squat',
      );
      expect(
        l10n.restPanelNextText(w, null, null, values, kg),
        'All sets done',
      );
    });
  });

  group('a weight typed in the other unit shows rounded', () {
    const lb = WeightUnit.lb;
    final kg80 = WeightUnit.kg.toKg(80);

    test('in fields, sets, targets and records', () {
      expect(l10n.weightField(kg80, lb), '176');
      expect(
        l10n.setText(
          WorkoutSet(weightKg: kg80, reps: 8),
          LoggingType.weightReps,
          lb,
        ),
        '176 × 8',
      );
      expect(
        l10n.itemSummary(
          ProgramItem(
            exerciseId: 'e',
            sets: 3,
            repMin: 8,
            restS: 90,
            targetKg: lb.toKg(45),
          ),
          WeightUnit.kg,
        ),
        '3 × 8 · 20.5 kg',
      );
      expect(l10n.liftedWeightText(kg80, lb), '176 lb');
    });

    test('but one typed in the shown unit keeps its decimals', () {
      expect(l10n.weightField(lb.toKg(12.25), lb), '12.25');
      expect(l10n.liftedWeightText(lb.toKg(12.25), lb), '12.25 lb');
    });

    test('a positive weight never reads as 0', () {
      expect(
        l10n.setText(
          const WorkoutSet(weightKg: 0.2, reps: 8),
          LoggingType.weightReps,
          lb,
        ),
        '0.44 × 8',
      );
      expect(l10n.liftedWeightText(lb.toKg(0.5), WeightUnit.kg), '0.23 kg');
    });

    test('an estimated one-rep max is always rounded', () {
      expect(l10n.estimatedWeightText(lb.toKg(225.4), lb), '225 lb');
      expect(l10n.estimatedWeightText(102.3, WeightUnit.kg), '102.5 kg');
    });

    test('volume keeps its own formatting', () {
      expect(l10n.weightText(kg80, lb), '176.4 lb');
      expect(l10n.weightText(kg80, lb), '176.4 lb');
    });
  });

  group('the workout page', () {
    const kg = WeightUnit.kg;
    const none = (weightKg: null, reps: null, durationS: null);
    final last = LastSession(
      date: DateTime(2026, 12, 7),
      workoutId: 'before',
      sets: [lift(72.5, 8), lift(70, 8)],
    );
    final bench = exercise('Bench', [
      lift(40, 8, type: SetType.warmup),
      lift(85, 8),
      lift(82.5, 7),
    ]).copyWith(goal: () => item('Bench', sets: 4, repMin: 6, repMax: 8));

    test('a set in a row has no unit, an added load its sign', () {
      expect(
        l10n.setRowText(lift(82.5, 7), LoggingType.weightReps, kg),
        '82.5 × 7',
      );
      expect(
        l10n.setRowText(lift(5, 7), LoggingType.weightedBodyweight, kg),
        '+5 × 7',
      );
      expect(
        l10n.setRowText(lift(0, 7), LoggingType.weightedBodyweight, kg),
        '7',
      );
      expect(
        l10n.setRowText(
          const WorkoutSet(durationS: 45),
          LoggingType.duration,
          kg,
        ),
        '45 s',
      );
    });

    test('a set and last time read weight first right to left', () {
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(
        ar.setRowText(lift(85, 7), LoggingType.weightReps, kg),
        '\u206685 × 7\u2069',
      );
      expect(
        ar.lastTimeStacked(bench, 1, lift(85, 7), kg),
        contains('\u206685 × 7\u2069'),
      );
    });

    test('the open card says the goal and the day of the last time', () {
      List<String> lines(LastSession? last, {bool known = true}) =>
          l10n.openCardLines(bench, last, kg, known: known, apart: false);
      expect(lines(last), ['Goal: 4 × 6–8 · last time Mon, Dec 7']);
      expect(lines(null), ['Goal: 4 × 6–8']);
      expect(l10n.openCardLines(bench, last, kg, known: true, apart: true), [
        'Goal: 4 × 6–8',
        'Last time Mon, Dec 7',
      ]);
      final free = bench.copyWith(goal: () => null, note: () => 'Slow');
      expect(l10n.openCardLines(free, null, kg, known: true, apart: false), [
        'First time',
        'Slow',
      ]);
      expect(l10n.openCardLines(free, null, kg, known: false, apart: false), [
        'Slow',
      ]);
    });

    test('a closed card says its plan, once done its working sets', () {
      final open = bench.copyWith(sets: [lift(85, 8), const WorkoutSet()]);
      String? line(LastSession? last, {bool known = true}) =>
          l10n.closedCardText(open, last, kg, known: known);
      expect(line(last), '4 × 6–8 · last 72.5 kg × 8');
      expect(line(null), '4 × 6–8 · first time');
      expect(line(null, known: false), '4 × 6–8');
      expect(
        l10n.closedCardText(bench, last, kg, known: true),
        '85 × 8 · 82.5 × 7',
      );
    });

    test('last time beside a set', () {
      expect(l10n.lastTimeColumn(bench, 0, lift(40, 8), kg), 'Warm-up');
      expect(l10n.lastTimeColumn(bench, 1, null, kg), '—');
      expect(l10n.lastTimeColumn(bench, 1, lift(80, 7), kg), '80 × 7');
      expect(l10n.lastTimeStacked(bench, 0, lift(40, 8), kg), 'Warm-up');
      expect(l10n.lastTimeStacked(bench, 1, null, kg), '—');
      expect(l10n.lastTimeStacked(bench, 1, lift(80, 7), kg), 'Last 80 × 7');
    });

    test('the rest bar names the set, the round or the exercise next', () {
      final session = workout('w', [
        bench,
        exercise('Curl', [lift(14, 11), const WorkoutSet()], group: 'A'),
        exercise('Row', [lift(35, 8), const WorkoutSet()], group: 'A'),
      ]);
      ({String title, String values}) next(
        SetRef? next,
        SetRef? after, {
        SetValues values = none,
        int? open,
      }) => l10n.restBarText(
        session,
        next,
        after,
        open ?? next?.exercise,
        (_) => values,
        kg,
      );
      expect(next((exercise: 0, set: 2), (exercise: 0, set: 1)), (
        title: 'Next: set 2',
        values: '82.5 kg × 7',
      ));
      expect(
        next(
          (exercise: 1, set: 1),
          (exercise: 2, set: 0),
          values: (weightKg: 14, reps: 11, durationS: null),
        ),
        (title: 'Next: round 2', values: 'A1 · 14 kg × 11'),
      );
      expect(next((exercise: 1, set: 0), (exercise: 0, set: 2)), (
        title: 'Next: Curl',
        values: 'A1 · 14 kg × 11',
      ));
      // With another card open the set alone would be read as that one's.
      expect(
        next((exercise: 0, set: 2), (exercise: 0, set: 1), open: 1).title,
        'Next: Bench',
      );
      expect(
        next((exercise: 1, set: 1), (exercise: 2, set: 0), open: 0).title,
        'Next: Curl',
      );
      expect(
        next((exercise: 1, set: 1), (exercise: 2, set: 0), open: 2).title,
        'Next: round 2',
      );
      // After a restart the set the rest followed may be unknown.
      expect(next((exercise: 0, set: 1), null).title, 'Next: Bench');
      expect(next((exercise: 2, set: 1), (exercise: 1, set: 1)), (
        title: 'Next: round 2',
        values: 'A2',
      ));
      expect(next(null, null), (title: 'All sets done', values: ''));
    });

    test('the stopwatch bar names its set and goal', () {
      final plank = exercise('Plank', const [
        WorkoutSet(),
        WorkoutSet(),
      ], type: LoggingType.duration);
      expect(l10n.stopwatchBarText(plank, 1), 'Plank · set 2');
      expect(
        l10n.stopwatchBarText(
          plank.copyWith(goal: () => item('Plank', durationS: 45)),
          1,
        ),
        'Plank · set 2 · goal 45 s',
      );
    });

    test('an effort chip says the reps left', () {
      expect(
        [
          for (final step in EffortScale.byFeel.steps)
            l10n.effortChipMeaning(step, EffortScale.byFeel),
        ],
        ['4+ left', '2–3 left', '1 left', '0 left', 'missed'],
      );
    });
  });

  group('a weight in a right-to-left language', () {
    test('keeps its number before its unit, alone and inside a set', () {
      for (final code in ['ar', 'he']) {
        final rtl = lookupAppLocalizations(Locale(code));
        expect(
          rtl.liftedWeightText(82.5, WeightUnit.kg),
          '\u206682.5 kg\u2069',
        );
        expect(
          rtl.estimatedWeightText(102.3, WeightUnit.kg),
          '\u2066102.5 kg\u2069',
        );
        expect(rtl.weightText(600, WeightUnit.kg), '\u2066600 kg\u2069');
        expect(
          rtl.setWithUnitText(
            const WorkoutSet(weightKg: 82.5, reps: 7),
            LoggingType.weightReps,
            WeightUnit.kg,
          ),
          '\u2066\u206682.5 kg\u2069 × 7\u2069',
        );
      }
    });

    test('is left as it is in a left-to-right language', () {
      expect(l10n.liftedWeightText(82.5, WeightUnit.kg), '82.5 kg');
    });
  });
}
