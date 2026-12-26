import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart' hide testWidgets;
import 'package:flutter_test/flutter_test.dart' as flutter_test;
import 'package:get_workout/app/router.dart';
import 'package:get_workout/core/widgets/plate_calculator.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/effort_views.dart';
import 'package:get_workout/features/workout/presentation/widgets/plates_row.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_row.dart';
import 'package:get_workout/features/workout/presentation/widgets/step_bar.dart';
import 'package:get_workout/features/workout/presentation/widgets/value_box.dart';
import 'package:get_workout/features/workout/presentation/widgets/workout_bottom_bar.dart';
import 'package:get_workout/features/workout/presentation/workout_page.dart';
import 'package:material_ui/material_ui.dart';

import '../features/programs/fixtures.dart';
import '../features/workout/fixtures.dart' show exercise, lift;
import 'training_world.dart';

/// The header reads `package:clock`: from the real time its elapsed time
/// grows with the date, until it no longer fits.
void testWidgets(String description, WidgetTesterCallback body) =>
    flutter_test.testWidgets(
      description,
      (tester) => withClock(Clock.fixed(flowStart), () => body(tester)),
    );

/// The workout page with the app's own cubits behind it: rows, boxes, the
/// keyboard and the bar at the bottom together.
void main() {
  final bench = exercise('bench', [
    lift(80, 8),
    lift(80, 7, done: false),
    lift(80, 7, done: false),
  ]).copyWith(goal: () => item('bench', sets: 3));
  final row = exercise('row', [
    lift(60, 10, done: false),
    lift(60, 10, done: false),
  ]);
  final plank = exercise('plank', const [
    WorkoutSet(),
    WorkoutSet(),
  ], type: LoggingType.duration);

  /// Opens the workout page on [exercises] in progress.
  Future<TrainingWorld> open(
    WidgetTester tester,
    List<WorkoutExercise> exercises, {
    bool premium = false,
    UserSettings? settings,
    SetRef? picked,
    List<WorkoutSet>? lastBench,
  }) async {
    final app = TrainingWorld(
      premium: premium,
      settings: settings,
      exercises: [
        move('bench'),
        move('row'),
        move('plank', type: LoggingType.duration),
      ],
    );
    app.workouts.stats['bench'] = ExerciseStats(
      last: LastSession(
        date: DateTime(2026, 11, 4),
        workoutId: 'before',
        sets: lastBench ?? [lift(77.5, 8), lift(77.5, 7)],
      ),
    );
    app.local.kept = LocalWorkouts(
      draft: Workout(
        id: 'w',
        startedAt: flowStart,
        name: 'Push',
        exercises: exercises,
      ),
      picked: picked,
    );
    await app.start(tester);
    unawaited(app.router.push(Routes.workout));
    await settle(tester);
    return app;
  }

  ActiveWorkoutCubit cubitOf(WidgetTester tester) =>
      tester.element(find.byType(WorkoutPage)).read<ActiveWorkoutCubit>();

  WorkoutSet setAt(WidgetTester tester, int exercise, int set) =>
      cubitOf(tester).state.workout!.exercises[exercise].sets[set];

  int doneCount(WidgetTester tester) =>
      cubitOf(tester).state.workout!.doneSetCount;

  List<SetRow> rows(WidgetTester tester) =>
      tester.widgetList<SetRow>(find.byType(SetRow)).toList();

  int openRow(WidgetTester tester) =>
      rows(tester).indexWhere((row) => row.open);

  Finder inBar(String text) =>
      find.descendant(of: find.byType(StepBar), matching: find.text(text));

  bool typing(WidgetTester tester) =>
      find.byType(StepBar).evaluate().isNotEmpty &&
      tester.testTextInput.isVisible;

  /// The keyboard as a phone puts it over the page.
  void keyboard(WidgetTester tester, {required bool up}) =>
      tester.view.viewInsets = up
      ? const FakeViewPadding(bottom: 300 * 3)
      : FakeViewPadding.zero;

  testWidgets('one tap logs the set with its shown values, opens the next '
      'and rests; a second tap at once does nothing', (tester) async {
    final app = await open(tester, [
      exercise('bench', const [
        WorkoutSet(),
        WorkoutSet(),
        WorkoutSet(),
      ]).copyWith(goal: () => item('bench')),
      row,
    ]);
    expect(rows(tester), hasLength(3), reason: 'only one card is open');
    expect(openRow(tester), 0);
    final check = tester.getCenter(logCheck());
    await tester.tapAt(check);
    await tester.pump(const Duration(milliseconds: 100));
    // Where the next row's check may now be.
    await tester.tap(logCheck(), warnIfMissed: false);
    await settle(tester);

    expect(doneCount(tester), 1);
    expect(setAt(tester, 0, 0), lift(77.5, 8));
    expect(openRow(tester), 1);
    expect(find.byType(RestBar), findsOneWidget);
    expect(find.text('Next: set 2'), findsOneWidget);
    await app.stop(tester);
  });

  testWidgets('typing goes from box to box over one keyboard and logs from '
      'the bar', (tester) async {
    final app = await open(tester, [bench, row]);
    await tester.tap(openBoxes().first);
    await tester.pump();
    expect(typing(tester), isTrue);

    await tester.tap(inBar('2.5').last);
    await tester.pump();
    expect(setAt(tester, 0, 1).weightKg, 82.5);
    tester.testTextInput.log.clear();
    await tester.tap(inBar('Reps'));
    await tester.pump();
    await tester.tap(inBar('1').first);
    await tester.pump();
    expect(setAt(tester, 0, 1).reps, 6);
    await tester.tap(inBar('kg'));
    await tester.pump();
    expect(typing(tester), isTrue);
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(contains('TextInput.hide')),
    );

    await tester.tap(inBar('Log'));
    await settle(tester);
    expect(setAt(tester, 0, 1), lift(82.5, 6));
    expect(typing(tester), isFalse);
    expect(openRow(tester), 2);
    await app.stop(tester);
  });

  testWidgets('a tap on a value of a closed row opens its box', (tester) async {
    final app = await open(tester, [bench, row]);
    await tester.tap(
      find
          .descendant(of: find.byType(SetRow).at(2), matching: find.text('7'))
          .last,
    );
    await tester.pump();
    await tester.pump();
    expect(openRow(tester), 2);
    expect(typing(tester), isTrue);
    await tester.enterText(
      find.descendant(of: openBoxes().at(1), matching: find.byType(TextField)),
      '9',
    );
    expect(setAt(tester, 0, 2).reps, 9);
    await app.stop(tester);
  });

  testWidgets('another row opening while typing ends it, by a tap or from '
      'outside', (tester) async {
    final app = await open(tester, [bench, row]);
    Future<void> typeInRow(int row) async {
      cubitOf(tester).selectSet((exercise: 0, set: row));
      await settle(tester);
      await tester.tap(openBoxes().first);
      await tester.pump();
      expect(typing(tester), isTrue);
    }

    for (final openOther in [
      () => tester.tapAt(
        tester.getRect(find.byType(SetRow).at(2)).centerRight -
            const Offset(10, 0),
      ),
      () async => cubitOf(tester).selectSet((exercise: 0, set: 2)),
    ]) {
      await typeInRow(1);
      await openOther();
      await settle(tester);
      expect(openRow(tester), 2);
      expect(find.byType(StepBar), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
    }
    await app.stop(tester);
  });

  testWidgets('a set without a weight is refused into its box', (tester) async {
    final app = await open(tester, [
      exercise('row', const [WorkoutSet(reps: 8)]),
    ]);
    await tester.tap(logCheck());
    await settle(tester);
    expect(doneCount(tester), 0);
    expect(find.text("Enter the set's values first."), findsOneWidget);
    expect(typing(tester), isTrue);
    expect(
      tester
          .widgetList<ValueBox>(openBoxes())
          .map((box) => (box.value.invalid, box.value.focusNode!.hasFocus)),
      [(true, true), (false, false)],
    );
    await tester.enterText(find.byType(TextField).first, '60');
    await tester.pump();
    await tester.tap(inBar('Log'));
    await settle(tester);
    expect(setAt(tester, 0, 0), lift(60, 8));
    await app.stop(tester);
  });

  testWidgets('a weight out of range is refused by both log buttons', (
    tester,
  ) async {
    final app = await open(tester, [bench]);
    await typeInBox(tester, 0, '99999');
    await tester.tap(inBar('Log'));
    await settle(tester);
    expect(doneCount(tester), 1);
    await tester.tap(logCheck());
    await settle(tester);
    expect(doneCount(tester), 1);
    expect(find.text("Enter the set's values first."), findsOneWidget);
    await app.stop(tester);
  });

  testWidgets('a weight more than double the set before asks first', (
    tester,
  ) async {
    final app = await open(tester, [bench]);
    await typeInBox(tester, 0, '180');
    await tester.tap(inBar('Log'));
    await settle(tester);
    expect(find.text('Log 180 kg?'), findsOneWidget);
    expect(
      find.text("That's far more than your last set (80 kg)."),
      findsOneWidget,
    );
    await tester.tap(find.text('Fix the weight'));
    await settle(tester);
    expect(doneCount(tester), 1);
    await tester.tap(logCheck());
    await settle(tester);
    await tester.tap(find.text('Log 180 kg'));
    await settle(tester);
    expect(setAt(tester, 0, 1), lift(180, 7));
    await app.stop(tester);
  });

  testWidgets('a done set is corrected without being unticked, then back to '
      'the set to do', (tester) async {
    final app = await open(tester, [bench]);
    await tester.tap(
      find.descendant(of: find.byType(SetRow).first, matching: find.text('80')),
    );
    await tester.pump();
    await tester.pump();
    expect(openRow(tester), 0);
    final field = find.byType(TextField).first;
    await tester.enterText(field, '');
    await tester.pump();
    expect(setAt(tester, 0, 0), lift(80, 8));
    await tester.tap(inBar('Reps'));
    await tester.pump();
    // Left empty, the box shows what is stored again.
    expect(
      find.descendant(of: openBoxes().first, matching: find.text('80')),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).at(1), '9');
    await tester.pump();
    await tester.tap(inBar('Done'));
    await settle(tester);
    expect(setAt(tester, 0, 0), lift(80, 9));
    expect(openRow(tester), 1);
    expect(typing(tester), isFalse);
    await app.stop(tester);
  });

  testWidgets('a done set keeps its values when what is typed ends up empty '
      'or out of range', (tester) async {
    final app = await open(tester, [bench], picked: (exercise: 0, set: 0));
    String text(int box) => tester
        .widget<TextField>(find.byType(TextField).at(box))
        .controller!
        .text;
    Future<void> type(int box, List<String> texts) async {
      for (final text in texts) {
        await tester.enterText(find.byType(TextField).at(box), text);
        await tester.pump();
      }
    }

    await tester.tap(openBoxes().first);
    await tester.pump();
    await type(0, ['8', '']);
    expect(text(0), isEmpty, reason: 'the typing is not answered in the box');
    expect(setAt(tester, 0, 0), lift(80, 8));
    await tester.tap(inBar('Reps'));
    await tester.pump();
    await tester.pump();
    await type(1, ['1', '12', '123', '1234', '12345']);
    expect(text(1), '12345');
    await tester.tap(inBar('Done'));
    await settle(tester);
    expect(setAt(tester, 0, 0), lift(80, 8));
    // A step still shows in the box.
    await tester.tap(
      find.descendant(of: find.byType(SetRow).first, matching: find.text('80')),
    );
    await tester.pump();
    await tester.pump();
    await type(0, ['85']);
    await tester.tap(inBar('2.5').last);
    await tester.pump();
    expect(text(0), '87.5');
    await app.stop(tester);
  });

  testWidgets('Done goes back to the set a done one was picked from', (
    tester,
  ) async {
    final app = await open(tester, [bench], picked: (exercise: 0, set: 2));
    await tester.tap(
      find.descendant(of: find.byType(SetRow).first, matching: find.text('80')),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(inBar('Done'));
    await settle(tester);
    expect(openRow(tester), 2);
    await app.stop(tester);
  });

  for (final (change, edit) in [
    ('removed', (ActiveWorkoutCubit cubit) => cubit.removeExercise(1)),
    ('moved', (ActiveWorkoutCubit cubit) => cubit.moveBlock(1, 2)),
  ]) {
    testWidgets('Done goes on from the corrected set when the exercise it was '
        'picked from was $change', (tester) async {
      final app = await open(
        tester,
        [bench, row, plank],
        picked: (exercise: 1, set: 1),
      );
      cubitOf(tester).selectSet((exercise: 0, set: 0));
      await settle(tester);
      await tester.tap(openBoxes().first);
      await tester.pump();
      edit(cubitOf(tester));
      await settle(tester);
      await tester.tap(inBar('Done'));
      await settle(tester);
      expect(cubitOf(tester).state.openSet, (exercise: 0, set: 1));
      await app.stop(tester);
    });
  }

  testWidgets('Not done takes a logged set back with its values', (
    tester,
  ) async {
    final app = await open(tester, [bench], picked: (exercise: 0, set: 0));
    await tester.tap(find.bySemanticsLabel(RegExp('^Not done, ')));
    await settle(tester);
    expect(setAt(tester, 0, 0), lift(80, 8, done: false));
    expect(openRow(tester), 0);
    await app.stop(tester);
  });

  testWidgets('a finished exercise closes and asks its effort on its card; '
      'the last one stays open above Finish workout', (tester) async {
    final app = await open(tester, [
      exercise('bench', [lift(80, 8, done: false)]),
      exercise('row', [lift(60, 8, done: false)]),
    ]);
    await tester.tap(logCheck());
    await settle(tester);
    expect(find.text('How hard was the last set?'), findsOneWidget);
    expect(find.text('80 × 8'), findsOneWidget);
    expect(rows(tester), hasLength(1));
    await tester.tap(find.text('Hard'));
    await settle(tester);
    expect(setAt(tester, 0, 0).rir, 1);
    expect(find.byType(FinishedEffort), findsOneWidget);

    await tester.tap(logCheck());
    await settle(tester);
    expect(find.byType(FinishedEffort), findsOneWidget);
    expect(rows(tester), hasLength(1));
    expect(openRow(tester), -1);
    expect(find.byType(FinishBar), findsOneWidget);
    await app.stop(tester);
  });

  testWidgets('a superset goes round by round and rests after each', (
    tester,
  ) async {
    final sets = [lift(20, 10, done: false), lift(20, 10, done: false)];
    final app = await open(tester, [
      exercise('bench', [
        lift(10, 10, type: SetType.warmup, done: false),
        ...sets,
      ], group: 'A'),
      exercise('row', sets, group: 'A'),
    ]);
    expect(rows(tester).map((row) => row.label), [
      'W', 'A1', 'A2', 'A1', 'A2', //
    ]);
    expect(find.text('Round 1'), findsOneWidget);
    for (final next in [1, 2, 3]) {
      expect(find.byType(RestBar), findsNothing);
      await tester.tap(logCheck());
      await settle(tester);
      expect(openRow(tester), next);
    }
    expect(find.text('Next: round 2'), findsOneWidget);
    expect(find.text('A1 · 20 kg × 10'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(logCheck());
      await settle(tester);
    }
    expect(find.text('A1 bench · 20 kg × 10'), findsOneWidget);
    expect(find.text('A2 row · 20 kg × 10'), findsOneWidget);
    await app.stop(tester);
  });

  testWidgets('a drop set is typed, dropped from and logged as one', (
    tester,
  ) async {
    final app = await open(tester, [
      exercise('row', [
        lift(
          60,
          10,
          type: SetType.drop,
          done: false,
          drops: const [Drop(weightKg: 40, reps: 8)],
        ),
      ]),
    ]);
    await tester.tap(find.text('Add drop'));
    await tester.pump();
    await typeInBox(tester, 4, '20');
    await typeInBox(tester, 5, '6');
    await tester.tap(inBar('1').last);
    await tester.pump();
    expect(setAt(tester, 0, 0).drops, const [
      Drop(weightKg: 40, reps: 8),
      Drop(weightKg: 20, reps: 7),
    ]);
    await tester.tap(find.bySemanticsLabel(RegExp('Remove drop')).first);
    await settle(tester);
    await tester.tap(logCheck());
    await settle(tester);
    final logged = setAt(tester, 0, 0);
    expect(logged.done, isTrue);
    expect(logged.drops, const [Drop(weightKg: 20, reps: 7)]);
    await app.stop(tester);
  });

  testWidgets('a stopwatch counts in its row and the bar, and Stop logs', (
    tester,
  ) async {
    final app = await open(tester, [plank]);
    await tester.tap(find.text('Start'));
    await settle(tester);
    expect(find.byType(StopwatchBar), findsOneWidget);
    expect(logCheck(), findsNothing);
    // The lead-in, then the set.
    app.now = app.now.add(const Duration(seconds: 3 + 27));
    await settle(tester);
    expect(find.text('0:27'), findsNWidgets(2));
    await tester.tap(find.text('Stop'));
    await settle(tester);
    expect(setAt(tester, 0, 0), const WorkoutSet(durationS: 27, done: true));
    expect(openRow(tester), 1);
    await app.stop(tester);
  });

  testWidgets('a second of the rest rebuilds the bar, not the rows', (
    tester,
  ) async {
    final app = await open(tester, [bench, row]);
    await tester.tap(logCheck());
    await settle(tester);
    final before = tester.widget<RestBar>(find.byType(RestBar)).time;
    final rebuilt = <Type>{};
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuilt.add(element.widget.runtimeType);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    app.now = app.now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    debugOnRebuildDirtyWidget = null;
    expect(tester.widget<RestBar>(find.byType(RestBar)).time, isNot(before));
    expect(rebuilt, contains(RestBar));
    expect(rebuilt, isNot(contains(SetRow)));
    expect(rebuilt, isNot(contains(WorkoutPage)));
    await app.stop(tester);
  });

  testWidgets('the page opens at its open row, however far down', (
    tester,
  ) async {
    final long = [for (var i = 0; i < 25; i++) lift(60, 10, done: false)];
    final app = await open(
      tester,
      [exercise('bench', long), exercise('row', long)],
      picked: (exercise: 1, set: 20),
    );
    final page = tester.getRect(find.byType(CustomScrollView).last);
    final opened = tester.getRect(find.byType(SetRow).at(openRow(tester)));
    expect(openRow(tester), 20);
    expect(opened.top, greaterThanOrEqualTo(page.top));
    expect(opened.bottom, lessThanOrEqualTo(page.bottom));
    await app.stop(tester);
  });

  testWidgets('the open row stays above the keyboard and the bar, and a '
      'finished exercise comes to the top', (tester) async {
    final long = [for (var i = 0; i < 12; i++) lift(60, 10, done: false)];
    final app = await open(
      tester,
      [exercise('bench', long), exercise('row', long)],
      picked: (exercise: 0, set: 11),
    );
    Rect openRect() => tester.getRect(find.byType(SetRow).at(openRow(tester)));
    final page = tester.getRect(find.byType(CustomScrollView).last);
    expect(openRect().bottom, lessThanOrEqualTo(page.bottom));

    await tester.tap(openBoxes().first);
    await tester.pump();
    keyboard(tester, up: true);
    await settle(tester);
    expect(
      openRect().bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(StepBar)).top),
    );
    keyboard(tester, up: false);
    for (var set = 0; set < 11; set++) {
      cubitOf(tester).toggleDone((exercise: 0, set: set));
    }
    cubitOf(tester).selectSet((exercise: 0, set: 11));
    await settle(tester);
    await tester.tap(logCheck());
    await settle(tester);
    expect(
      tester.getRect(find.text('How hard was the last set?')).top,
      greaterThan(page.top),
    );
    expect(cubitOf(tester).state.openSet, (exercise: 1, set: 0));
    expect(
      openRect().bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(RestBar)).top),
    );
    await app.stop(tester);
  });

  testWidgets('a screen reader hears that a value is only suggested', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = await open(tester, [
      exercise('bench', const [WorkoutSet(), WorkoutSet()]),
    ]);
    expect(
      tester.getSemantics(find.bySemanticsLabel('kg').first),
      isSemantics(isTextField: true, value: '77.5, suggested'),
    );
    semantics.dispose();
    await app.stop(tester);
  });

  testWidgets('holding the open exercise\'s header moves it', (tester) async {
    final app = await open(tester, [bench, row, plank]);
    final hold = await tester.startGesture(
      tester.getCenter(find.text('bench')),
    );
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(SetRow), findsNothing, reason: 'every card closes');
    for (var i = 0; i < 10; i++) {
      await hold.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await hold.up();
    await settle(tester);
    final names = [
      for (final e in cubitOf(tester).state.workout!.exercises) e.name,
    ];
    expect(names.first, isNot('bench'));
    expect(names, unorderedEquals(['bench', 'row', 'plank']));
    // Still the open one, at the same set.
    expect(rows(tester), hasLength(3));
    expect(openRow(tester), 1);
    await app.stop(tester);
  });

  group('the options of a set', () {
    Future<void> openOptions(WidgetTester tester, int row) async {
      await tester.tap(find.bySemanticsLabel(RegExp('^Set options, ')).at(row));
      await settle(tester);
    }

    testWidgets('show the plates of its weight, which open in full', (
      tester,
    ) async {
      final app = await open(tester, [bench], premium: true);
      await openOptions(tester, 1);
      expect(find.text('bench · set 2 of 3'), findsOneWidget);
      expect(find.text('30 kg / side'), findsOneWidget);
      expect(find.text('25 + 5 · 20 kg bar'), findsOneWidget);
      await tester.tap(find.byType(PlatesRow));
      await settle(tester);
      expect(
        tester.widget<PlateCalculator>(find.byType(PlateCalculator)).target,
        '80 kg',
      );
      await app.stop(tester);
    });

    testWidgets('say the whole of last time, drops too', (tester) async {
      final app = await open(
        tester,
        [bench],
        lastBench: [
          lift(25, 12),
          lift(25, 10, drops: const [Drop(weightKg: 20, reps: 8)]),
        ],
      );
      expect(find.text('25 × 10'), findsOneWidget);
      await openOptions(tester, 1);
      expect(find.text('Last time: 25 kg × 10 · 20 × 8'), findsOneWidget);
      await tester.tapAt(const Offset(200, 80));
      await settle(tester);
      await openOptions(tester, 2);
      expect(find.textContaining('Last time: '), findsNothing);
      await app.stop(tester);
    });

    testWidgets('have locked plates for a free user', (tester) async {
      final app = await open(tester, [bench]);
      await openOptions(tester, 1);
      expect(find.text('Plates per side'), findsOneWidget);
      expect(find.text('30 kg / side'), findsNothing);
      await app.stop(tester);
    });

    testWidgets('have no plates once turned off', (tester) async {
      final app = await open(
        tester,
        [bench],
        premium: true,
        settings: UserSettings(
          weightUnit: WeightUnit.kg,
          lengthUnit: LengthUnit.cm,
          platesInWorkout: false,
          warmups: const WarmupSettings(scheme: WarmupScheme.off),
          restTimer: const RestTimerSettings(notify: false),
          seenTips: Tip.values.toSet(),
        ),
      );
      await openOptions(tester, 1);
      expect(find.text('Remove set'), findsOneWidget);
      expect(find.byType(PlatesRow), findsNothing);
      await app.stop(tester);
    });

    testWidgets('rate a done set; the chosen step again clears it', (
      tester,
    ) async {
      final app = await open(tester, [bench]);
      await openOptions(tester, 1);
      expect(find.byType(SetEffortRow), findsNothing);
      await tester.tapAt(const Offset(200, 80));
      await settle(tester);
      await openOptions(tester, 0);
      expect(find.text('How hard was set 1?'), findsOneWidget);
      await tester.tap(find.text('Max'));
      await tester.pump();
      expect(setAt(tester, 0, 0).rir, 0);
      await tester.tap(find.text('Max'));
      await tester.pump();
      expect(setAt(tester, 0, 0).rir, isNull);
      await app.stop(tester);
    });

    testWidgets('stay with a set its new kind moves, and close with it', (
      tester,
    ) async {
      final app = await open(tester, [bench]);
      await openOptions(tester, 2);
      await tester.tap(find.text('Warm-up'));
      await settle(tester);
      expect(setAt(tester, 0, 0).type, SetType.warmup);
      await tester.enterText(find.byType(TextField).last, 'Easy');
      expect(setAt(tester, 0, 0).note, 'Easy');
      await tester.tap(find.text('Remove set'));
      await settle(tester);
      expect(find.text('Remove set'), findsNothing);
      expect(rows(tester), hasLength(2));
      expect(setAt(tester, 0, 0), lift(80, 8));
      await app.stop(tester);
    });

    testWidgets('close when the workout ends under them', (tester) async {
      final app = await open(tester, [bench]);
      await openOptions(tester, 1);
      unawaited(cubitOf(tester).discard());
      await settle(tester);
      expect(find.text('Remove set'), findsNothing);
      expect(find.byType(WorkoutPage), findsNothing);
      await app.stop(tester);
    });
  });

  group('an exercise finished far from the next one to do', () {
    final far = [
      for (var i = 0; i < 9; i++)
        exercise('done $i', [lift(60, 10), lift(60, 10)]),
    ];

    /// Logs the last set of the last exercise, the second one being to do;
    /// its card then stays, the question over the rest bar.
    Future<TrainingWorld> finishLast(
      WidgetTester tester, {
      bool fromBar = false,
    }) async {
      final app = await open(
        tester,
        [
          far.first,
          exercise('to do', [
            for (var i = 0; i < 5; i++) lift(60, 10, done: false),
          ]),
          ...far.skip(1),
          exercise('last', [lift(60, 10), lift(60, 10, done: false)]),
        ],
        picked: (exercise: 10, set: 1),
      );
      final before = tester.getTopLeft(find.text('last')).dy;
      if (fromBar) {
        await tester.tap(openBoxes().first);
        await tester.pump();
        final log = tester.getCenter(inBar('Log'));
        await tester.tapAt(log);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tapAt(log);
      } else {
        await tester.tap(logCheck());
      }
      await settle(tester);
      expect(cubitOf(tester).state.openSet, (exercise: 1, set: 0));
      final bar = tester.getRect(find.byType(RestBar));
      expect(
        before - tester.getTopLeft(find.text('last')).dy,
        inInclusiveRange(0, bar.height),
        reason: 'only as far up as the bar needs',
      );
      expect(tester.getRect(find.text('Moderate')).bottom, lessThan(bar.top));
      return app;
    }

    void expectOpenRowInView(WidgetTester tester) {
      final opened = tester.getRect(find.byType(SetRow).at(openRow(tester)));
      final page = tester.getRect(find.byType(CustomScrollView).last);
      expect(opened.top, greaterThanOrEqualTo(page.top));
      expect(opened.bottom, lessThanOrEqualTo(page.bottom));
    }

    testWidgets('stays in view until its effort is answered', (tester) async {
      final app = await finishLast(tester);
      await tester.tap(find.text('Moderate'));
      await settle(tester);
      expect(setAt(tester, 10, 1).rir, isNotNull);
      expectOpenRowInView(tester);
      await app.stop(tester);
    });

    testWidgets('gives way at once when its effort is known', (tester) async {
      final app = await finishLast(tester);
      await tester.tap(find.text('Moderate'));
      await settle(tester);
      cubitOf(tester).selectSet((exercise: 10, set: 1));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Not done, ')));
      await settle(tester);
      expect(cubitOf(tester).state.openSet, (exercise: 10, set: 1));
      await tester.tap(logCheck());
      await settle(tester);
      expect(cubitOf(tester).state.openSet, (exercise: 1, set: 0));
      expect(setAt(tester, 10, 1).rir, isNotNull);
      expectOpenRowInView(tester);
      await app.stop(tester);
    });

    testWidgets('stays in view until the bar is touched', (tester) async {
      // Logged from the bar, whose second tap must not count.
      final app = await finishLast(tester, fromBar: true);
      await tester.tap(find.text('+15 s'));
      await settle(tester);
      expectOpenRowInView(tester);
      await app.stop(tester);
    });

    testWidgets('stays in view until a row is opened', (tester) async {
      final app = await finishLast(tester);
      await tester.tap(find.text('last'));
      await settle(tester);
      expect(cubitOf(tester).state.openSet?.exercise, 10);
      expectOpenRowInView(tester);
      // The rest leads to the other card's set, so by its name.
      expect(find.text('Next: to do'), findsOneWidget);
      await app.stop(tester);
    });

    testWidgets('gives way to the open row typed in', (tester) async {
      final app = await finishLast(tester);
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, 2000),
      );
      await settle(tester);
      await tester.tap(openBoxes().first);
      await tester.pump();
      keyboard(tester, up: true);
      await settle(tester);
      expect(typing(tester), isTrue);
      expectOpenRowInView(tester);
      keyboard(tester, up: false);
      await app.stop(tester);
    });
  });

  group('an exercise finished over the keyboard', () {
    /// Logs the last set of an exercise from the bar on a small phone, the
    /// one under it with [doneNext] sets above its open row; the keyboard,
    /// a high one unless [keyboard] says else, is then still up.
    Future<TrainingWorld> finish(
      WidgetTester tester, {
      int doneNext = 0,
      double keyboard = 380,
    }) async {
      final app = await open(tester, [
        for (var i = 0; i < 2; i++) exercise('done $i', [lift(60, 10)]),
        exercise('first', [lift(60, 10), lift(60, 10, done: false)]),
        exercise('next', [
          for (var i = 0; i < doneNext; i++) lift(60, 10),
          lift(60, 10, done: false),
        ]),
        for (var i = 0; i < 9; i++) exercise('later $i', [lift(60, 10)]),
      ]);
      tester.view.physicalSize = const Size(393 * 3, 667 * 3);
      await tester.tap(openBoxes().first);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
      await settle(tester);
      await tester.tap(inBar('Log'));
      await tester.pump();
      await tester.pump();
      expect(cubitOf(tester).state.openSet, (exercise: 3, set: doneNext));
      return app;
    }

    /// Lowers the keyboard as a phone does, step by step.
    Future<void> lower(WidgetTester tester) async {
      final from = tester.view.viewInsets.bottom;
      for (final part in [0.6, 0.3, 0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: from * part);
        await tester.pump();
        await tester.pump();
      }
      await settle(tester);
    }

    Rect page(WidgetTester tester) =>
        tester.getRect(find.byType(CustomScrollView).last);

    void expectOnTop(WidgetTester tester) {
      expect(
        tester.getTopLeft(find.text('first')).dy - page(tester).top,
        inInclusiveRange(0, 40),
      );
      expect(
        tester.getRect(find.text('Moderate')).bottom,
        lessThan(page(tester).bottom),
      );
    }

    testWidgets('comes to the top with the next one once it closes', (
      tester,
    ) async {
      final app = await finish(tester);
      final row = find.byType(SetRow).at(openRow(tester));
      expect(
        page(tester).contains(tester.getRect(row).bottomCenter),
        isFalse,
        reason: 'the two do not fit over the keyboard',
      );
      await lower(tester);
      expectOnTop(tester);
      expect(tester.getRect(row).bottom, lessThan(page(tester).bottom));
      await app.stop(tester);
    });

    for (final keyboard in [380.0, 0.0]) {
      testWidgets('goes to the top when only the start of the next one fits '
          'under it, keyboard $keyboard', (tester) async {
        final app = await finish(tester, doneNext: 9, keyboard: keyboard);
        await lower(tester);
        expectOnTop(tester);
        expect(
          tester.getTopLeft(find.text('next')).dy,
          lessThan(page(tester).bottom),
        );
        await app.stop(tester);
      });
    }

    testWidgets('stays where the user scrolled to', (tester) async {
      final app = await finish(tester);
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -300),
      );
      await tester.pump();
      double place() => tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView).last,
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels;
      final before = place();
      await lower(tester);
      expect(place(), before);
      await app.stop(tester);
    });
  });

  testWidgets('the rest bar names the exercise once another card is open', (
    tester,
  ) async {
    final app = await open(tester, [bench, row]);
    await tester.tap(logCheck());
    await settle(tester);
    expect(find.text('Next: set 3'), findsOneWidget);
    await tester.tap(find.text('row'));
    await settle(tester);
    expect(find.text('Next: bench'), findsOneWidget);
    await app.stop(tester);
  });
}
