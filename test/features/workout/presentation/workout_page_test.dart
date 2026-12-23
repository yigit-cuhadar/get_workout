import 'package:bloc_test/bloc_test.dart';
import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_review/forge_review.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/equipment_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/presentation/exercise_picker_page.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/progression.dart';
import 'package:get_workout/features/workout/domain/progression_card.dart';
import 'package:get_workout/features/workout/domain/progression_step.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/rest_timer_cubit.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_row.dart';
import 'package:get_workout/features/workout/presentation/widgets/workout_bottom_bar.dart';
import 'package:get_workout/features/workout/presentation/workout_page.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../app/review_prompt_stand_in.dart';
import '../fixtures.dart';
import '../../../fake_analytics.dart';

class _MockWorkout extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

class _MockRestTimer extends MockCubit<RestTimerState>
    implements RestTimerCubit {}

class _MockSettings extends MockCubit<SettingsState> implements SettingsCubit {}

class _MockEntitlement extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

class _MockCatalogue extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

class _MockPrograms extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class _MockEquipment extends MockCubit<EquipmentState>
    implements EquipmentCubit {}

class _MockBodyModel extends MockCubit<BodyModelState>
    implements BodyModelCubit {}

void main() {
  setUpAll(() => registerFallbackValue(0.0));

  late _MockWorkout cubit;
  late _MockRestTimer timer;
  var stepSaves = true;

  final squat = exercise('Squat', [
    lift(100, 5),
    lift(100, 5, done: false),
  ]).copyWith(goal: () => item('Squat', sets: 2, repMin: 5, repMax: 8));

  ActiveWorkoutState active(
    List<WorkoutExercise> exercises, {
    Rest? rest,
    SetRef? picked,
  }) => ActiveWorkoutState(
    status: WorkoutStatus.active,
    workout: Workout(
      id: 'w',
      startedAt: clock.now(),
      name: 'Legs',
      exercises: exercises,
    ),
    rest: rest,
    picked: picked,
    weightUnit: WeightUnit.kg,
  );

  late MockReviews review;

  Future<void> pump(
    WidgetTester tester,
    ActiveWorkoutState state, {
    RestTimerState rest = const RestTimerState(),
    ProgressionCard? progression,
    List<Program> programs = const [],
    ReviewHistory reviews = askedThisVersion,
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 2600)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(sl.reset);
    review = registerReviewPrompt(history: reviews);
    cubit = _MockWorkout();
    whenListen(
      cubit,
      const Stream<ActiveWorkoutState>.empty(),
      initialState: state,
    );
    when(() => cubit.canEdit).thenReturn(true);
    when(() => cubit.pageOpened()).thenReturn(null);
    when(() => cubit.progressionCard(any())).thenReturn(progression);
    when(() => cubit.useProgression(any())).thenReturn(null);
    when(() => cubit.hideProgression(any())).thenReturn(null);
    when(() => cubit.undoProgression(any())).thenReturn(null);
    when(() => cubit.dismissProgressionLock()).thenReturn(null);
    when(() => cubit.pickProgressionStep(any(), any()))
        .thenAnswer((_) async => stepSaves);
    when(() => cubit.roundRestS(any())).thenReturn(90);
    when(() => cubit.exerciseRestS(any())).thenReturn(90);
    when(() => cubit.warmupSettings).thenReturn(const WarmupSettings());
    timer = _MockRestTimer();
    whenListen(timer, const Stream<RestTimerState>.empty(), initialState: rest);
    final settings = _MockSettings();
    when(() => settings.state).thenReturn(
      const SettingsState(
        UserSettings(weightUnit: WeightUnit.kg, lengthUnit: LengthUnit.cm),
        loaded: true,
      ),
    );
    final catalogue = _MockCatalogue();
    when(() => catalogue.state).thenReturn(const CatalogueReady([]));
    final programList = _MockPrograms();
    when(() => programList.state).thenReturn(
      ProgramListState(status: ProgramListStatus.ready, programs: programs),
    );
    final equipment = _MockEquipment();
    when(() => equipment.state).thenReturn(const EquipmentState(null));
    final body = _MockBodyModel();
    when(() => body.state).thenReturn(const BodyModelFailed());
    when(body.load).thenAnswer((_) async {});
    // A Premium user: the summary leaves without the workout paywall.
    final entitlement = _MockEntitlement();
    when(() => entitlement.state)
        .thenReturn(const EntitlementActive(Entitlement(isActive: true)));
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          RepositoryProvider.value(value: fakeAnalytics()),
          BlocProvider<ActiveWorkoutCubit>.value(value: cubit),
          BlocProvider<RestTimerCubit>.value(value: timer),
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<ExerciseCatalogueCubit>.value(value: catalogue),
          BlocProvider<EquipmentCubit>.value(value: equipment),
          BlocProvider<ProgramListCubit>.value(value: programList),
          BlocProvider<BodyModelCubit>.value(value: body),
          BlocProvider<EntitlementCubit>.value(value: entitlement),
        ],
        child: MaterialApp.router(
          theme: AppPreset.shipped.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const WorkoutPage()),
              // Stands in for the picker; its button picks the bench.
              GoRoute(
                path: '${Routes.workout}/$pickStepPath',
                builder: (context, _) => TextButton(
                  onPressed: () => context.pop([move('bench')]),
                  child: const Text('Pick'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the header: the name, the place under it, the time', (
    tester,
  ) async {
    await pump(tester, active([squat], picked: (exercise: 0, set: 1)));
    expect(find.text('Legs'), findsOneWidget);
    expect(find.text('Exercise 1 of 1'), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);
    final title = tester.getRect(find.text('Legs'));
    expect(
      tester.getRect(find.text('Exercise 1 of 1')).top,
      greaterThanOrEqualTo(title.bottom),
    );
    expect(tester.getRect(find.text('0:00')).left, greaterThan(title.right));
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('an empty workout says how to begin, without rows', (
    tester,
  ) async {
    await pump(tester, active(const []));
    expect(find.text('Add exercises to start logging.'), findsOneWidget);
    expect(find.text('Legs'), findsOneWidget);
    expect(find.byType(SetRow), findsNothing);
  });

  testWidgets('a rest shows at the bottom with the set after it, the rows '
      'staying', (tester) async {
    await pump(
      tester,
      active(
        [squat],
        rest: Rest(
          endsAt: clock.now().add(const Duration(seconds: 72)),
          after: (exercise: 0, set: 0),
        ),
      ),
      rest: const RestTimerState(
        phase: RestPhase.running,
        remainingS: 72,
        totalS: 90,
      ),
    );
    expect(find.byType(SetRow), findsNWidgets(2));
    final bar = find.byType(RestBar);
    for (final text in ['1:12', 'Next: set 2', '100 kg × 5']) {
      expect(
        find.descendant(of: bar, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    when(() => cubit.extendRest()).thenReturn(null);
    when(() => cubit.skipRest()).thenReturn(null);
    await tester.tap(find.text('+15 s'));
    verify(() => cubit.extendRest()).called(1);
    await tester.tap(find.text('Skip'));
    verify(() => cubit.skipRest()).called(1);
  });

  testWidgets('every set done offers to finish, no row open', (tester) async {
    final done = squat.copyWith(sets: [lift(100, 5), lift(100, 5)]);
    await pump(tester, active([done]));
    expect(find.text('Finish workout'), findsOneWidget);
    expect(
      tester.widgetList<SetRow>(find.byType(SetRow)).map((row) => row.open),
      [false, false],
    );
  });

  group('the progression card', () {
    setUp(() => stepSaves = true);

    const step = (kg: 2.5, source: StepSource.equipment);
    const target = ProgressionTarget(
      sets: [
        (weightKg: 102.5, reps: 5, durationS: null),
        (weightKg: 102.5, reps: 5, durationS: null),
      ],
      reason: ProgressionReason.stepUp,
      setsDone: 2,
      topReps: 8,
      range: (low: 5, high: 8),
    );

    ProgressionCard card(ProgressionCardKind kind) => (
      kind: kind,
      offer: const ProgressionOffer(
        target: target,
        step: step,
        automatic: step,
      ),
    );

    final open = active([squat], picked: (exercise: 0, set: 1));

    testWidgets('says today\'s target, why and the step', (tester) async {
      await pump(tester, open, progression: card(ProgressionCardKind.suggest));
      expect(find.text('Today: 102.5 kg × 5–8'), findsOneWidget);
      expect(find.text('Every set reached 8 reps last time.'), findsOneWidget);
      expect(find.text('+2.5 kg'), findsOneWidget);
    });

    testWidgets('Use and Not today go to the workout', (tester) async {
      await pump(tester, open, progression: card(ProgressionCardKind.suggest));
      await tester.tap(find.text('Use'));
      verify(() => cubit.useProgression(0)).called(1);
      await tester.tap(find.text('Not today'));
      verify(() => cubit.hideProgression(0)).called(1);
    });

    for (final (kind, text) in [
      (ProgressionCardKind.suggest, 'A2 · Today: 102.5 kg × 5–8'),
      (ProgressionCardKind.autofilled, 'A2 · Targets raised from last time'),
      (ProgressionCardKind.locked, "A2 · Today's target is ready"),
    ]) {
      testWidgets('in a superset says whose it is: ${kind.name}', (
        tester,
      ) async {
        await pump(
          tester,
          active(
            [
              squat.copyWith(group: () => 'A'),
              exercise('Bench', [lift(80, 8, done: false)], group: 'A'),
            ],
            picked: (exercise: 1, set: 0),
          ),
          progression: card(kind),
        );
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('the step chip opens the sheet and saves a pick', (
      tester,
    ) async {
      await pump(tester, open, progression: card(ProgressionCardKind.suggest));
      await tester.tap(find.text('+2.5 kg'));
      await tester.pumpAndSettle();
      expect(find.text('Weight step · Squat'), findsOneWidget);
      expect(find.text('Automatic'), findsOneWidget);
      expect(find.text('2.5 kg, usual for this equipment'), findsOneWidget);
      expect(find.text('Other…'), findsOneWidget);
      await tester.tap(find.text('5 kg'));
      await tester.pumpAndSettle();
      verify(() => cubit.pickProgressionStep(0, 5)).called(1);
    });

    testWidgets('a step that could not be saved says so', (tester) async {
      stepSaves = false;
      await pump(tester, open, progression: card(ProgressionCardKind.suggest));
      await tester.tap(find.text('+2.5 kg'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 kg'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't save settings. Try again"), findsOneWidget);
      expect(find.text('+2.5 kg'), findsOneWidget);
    });

    testWidgets('Automatic takes the pick back', (tester) async {
      final picked = (
        kind: ProgressionCardKind.suggest,
        offer: const ProgressionOffer(
          target: target,
          step: (kg: 1.0, source: StepSource.picked),
          automatic: step,
        ),
      );
      await pump(tester, open, progression: picked);
      await tester.tap(find.text('+1 kg'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Automatic'));
      await tester.pumpAndSettle();
      verify(() => cubit.pickProgressionStep(0, null)).called(1);
    });

    testWidgets('auto-filled targets offer Undo', (tester) async {
      await pump(
        tester,
        open,
        progression: card(ProgressionCardKind.autofilled),
      );
      expect(find.text('Targets raised from last time'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      verify(() => cubit.undoProgression(0)).called(1);
    });

    testWidgets('a free user sees the locked card and can close it', (
      tester,
    ) async {
      await pump(tester, open, progression: card(ProgressionCardKind.locked));
      expect(find.text('Today\'s target is ready'), findsOneWidget);
      expect(find.text('Today: 102.5 kg × 5–8'), findsNothing);
      expect(find.text('See Premium'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      verify(() => cubit.dismissProgressionLock()).called(1);
    });
  });

  testWidgets('a group says its rest after each round', (tester) async {
    await pump(
      tester,
      active([
        squat.copyWith(group: () => 'A'),
        exercise('Bench', [lift(80, 8, done: false)], group: 'A'),
      ]),
    );
    expect(find.text('Superset A · rest after each round 1:30'), findsWidgets);
  });

  testWidgets('the exercise menu lists its actions in the workout', (
    tester,
  ) async {
    await pump(tester, active([squat], picked: (exercise: 0, set: 1)));
    await tester.tap(find.bySemanticsLabel('Exercise options').first);
    await tester.pumpAndSettle();
    for (final label in [
      'Swap exercise',
      'Exercise details',
      'Add note',
      'Rest time · 1:30',
      'Warm-up sets',
      'Remove exercise',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('Finish shows its loading state while finishing', (tester) async {
    final state = active([squat], picked: (exercise: 0, set: 1));
    await pump(
      tester,
      ActiveWorkoutState(
        status: WorkoutStatus.finishing,
        workout: state.workout,
        picked: state.picked,
      ),
    );
    final finish = tester.widget<ForgeButton>(
      find.widgetWithText(ForgeButton, 'Finish'),
    );
    expect(finish.loading, isTrue);
    expect(find.byType(Progress), findsOneWidget);
  });

  testWidgets('Finish workout shows its loading state while finishing', (
    tester,
  ) async {
    final state = active([
      exercise('Squat', [lift(100, 5)]),
    ]);
    await pump(
      tester,
      ActiveWorkoutState(
        status: WorkoutStatus.finishing,
        workout: state.workout,
      ),
    );
    expect(tester.widget<FinishBar>(find.byType(FinishBar)).loading, isTrue);
  });

  testWidgets('a swap refused as the workout is full says so', (tester) async {
    await pump(tester, active([squat], picked: (exercise: 0, set: 1)));
    final bench = move('bench');
    registerFallbackValue(bench);
    when(() => cubit.knownExercises).thenReturn({'bench': bench});
    for (final swapped in [true, false]) {
      when(() => cubit.swapExercise(any(), any(), any())).thenReturn(swapped);
      await tester.tap(find.bySemanticsLabel('Exercise options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Swap exercise'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't add it: the workout is full."),
        swapped ? findsNothing : findsOneWidget,
      );
    }
    verify(() => cubit.swapExercise(0, bench, 'en')).called(2);
  });

  testWidgets('Swap leaves the menu once every set is done', (tester) async {
    final done = exercise('Squat', [lift(100, 5)]);
    await pump(tester, active([done, squat], picked: (exercise: 0, set: 0)));
    await tester.tap(find.bySemanticsLabel('Exercise options').first);
    await tester.pumpAndSettle();
    expect(find.text('Exercise details'), findsOneWidget);
    expect(find.text('Swap exercise'), findsNothing);
  });

  testWidgets('the workout note is a card whose Add opens the sheet', (
    tester,
  ) async {
    await pump(tester, active([squat], picked: (exercise: 0, set: 1)));
    when(() => cubit.setNote(any())).thenReturn(null);
    // The page's list, not a field's own scrollable.
    await tester.scrollUntilVisible(
      find.text('Workout note'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Tight shoulder');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    verify(() => cubit.setNote('Tight shoulder')).called(1);
  });

  testWidgets('the open card\'s menu opens on one tap', (tester) async {
    final bench = exercise('Bench', [
      lift(60, 8, type: SetType.warmup, done: false),
      lift(80, 8, done: false),
    ]);
    await pump(tester, active([squat, bench], picked: (exercise: 1, set: 1)));
    final options = find.bySemanticsLabel('Exercise options');
    await tester.tap(options.last);
    await tester.pumpAndSettle();
    expect(find.text('Swap exercise'), findsOneWidget);
  });

  testWidgets('the open card\'s menu opens on one tap, on a warm-up too', (
    tester,
  ) async {
    final rdl = exercise('Romanian Deadlift', [
      lift(60, 8, type: SetType.warmup, done: false),
      lift(70, 8, type: SetType.warmup, done: false),
      lift(100, 8, done: false),
    ]).copyWith(goal: () => item('Romanian Deadlift', sets: 1));
    await pump(tester, active([rdl, squat], picked: (exercise: 0, set: 0)));
    await tester.tap(find.bySemanticsLabel('Exercise options').first);
    await tester.pumpAndSettle();
    expect(find.text('Swap exercise'), findsOneWidget);
  });

  testWidgets('a program day goes by its day name in the header', (
    tester,
  ) async {
    final state = active([squat], picked: (exercise: 0, set: 1));
    await pump(
      tester,
      ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: Workout(
          id: 'w',
          startedAt: clock.now(),
          programId: 'p1',
          dayIndex: 0,
          name: 'Upper/Lower 4-Day · Lower 1',
          exercises: state.workout!.exercises,
        ),
        picked: state.picked,
      ),
      programs: const [
        Program(
          id: 'p1',
          name: 'Upper/Lower 4-Day',
          days: [ProgramDay(name: 'Lower 1', items: [])],
        ),
      ],
    );
    expect(find.text('Lower 1'), findsOneWidget);
    expect(find.text('Exercise 1 of 1'), findsOneWidget);
  });

  testWidgets('the header has no place once every set is done', (tester) async {
    await pump(
      tester,
      active(
        [
          exercise('Squat', [lift(100, 5)]),
        ],
        picked: (exercise: 0, set: 0),
      ),
    );
    expect(find.text('Legs'), findsOneWidget);
    expect(find.textContaining('Exercise 1'), findsNothing);
  });

  group('summary', () {
    final day = DateTime(2026, 11, 13, 18);
    ActiveWorkoutState finished({
      String? programId,
      WorkoutSummary summary = const WorkoutSummary(
        duration: Duration(minutes: 52),
        volumeKg: 12400,
        setCount: 18,
        exerciseCount: 6,
      ),
      List<ProgramItem>? dayChanges,
    }) => ActiveWorkoutState(
      status: WorkoutStatus.finished,
      workout: Workout(
        id: 'w',
        startedAt: day,
        finishedAt: day.add(const Duration(minutes: 52)),
        programId: programId,
        dayIndex: programId == null ? null : 0,
        name: 'Push',
        exercises: [squat],
      ),
      summary: summary,
      dayChanges: dayChanges,
    );
    const program = Program(
      id: 'p',
      name: 'Push Pull Legs',
      days: [ProgramDay(name: 'Push', items: [])],
    );

    testWidgets('a free workout offers Save as program; Done closes it', (
      tester,
    ) async {
      await pump(tester, finished());
      expect(find.text('Workout done · Fri, Nov 13'), findsOneWidget);
      expect(find.text('Save as program'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Your sets'), 200);
      expect(find.text('Squat'), findsOneWidget);
      when(() => cubit.summaryShown()).thenReturn(null);
      await tester.tap(find.text('Done'));
      verify(() => cubit.summaryShown()).called(1);
    });

    testWidgets('the second workout asks for a review; Yes! opens the '
        'store\'s prompt', (tester) async {
      await pump(
        tester,
        finished(),
        reviews: const ReviewHistory(events: 1, lastEventId: 'v'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Enjoying GetWorkout?'), findsOneWidget);
      await tester.tap(find.text('Yes!'));
      await tester.pumpAndSettle();
      expect(find.text('Enjoying GetWorkout?'), findsNothing);
      verify(review.requestReview).called(1);
    });

    testWidgets('Not really thanks in the same dialog; Close leaves the '
        'summary', (tester) async {
      await pump(
        tester,
        finished(),
        reviews: const ReviewHistory(events: 1, lastEventId: 'v'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Not really'));
      await tester.pumpAndSettle();
      expect(find.text('Thanks for telling us'), findsOneWidget);
      expect(find.text('Write to us'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Thanks for telling us'), findsNothing);
      expect(find.text('Save as program'), findsOneWidget);
      verifyNever(review.requestReview);
    });

    testWidgets('the first workout ever, with its paywall, counts without '
        'asking', (tester) async {
      await pump(
        tester,
        finished(
          summary: const WorkoutSummary(
            duration: Duration(minutes: 52),
            volumeKg: 12400,
            setCount: 18,
            exerciseCount: 6,
            firstEver: true,
          ),
        ),
        reviews: const ReviewHistory(events: 1, lastEventId: 'v'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Enjoying GetWorkout?'), findsNothing);
      verify(
        () => review.save(const ReviewHistory(events: 2, lastEventId: 'w')),
      ).called(1);
    });

    testWidgets('compares with the day\'s last workout', (tester) async {
      await pump(
        tester,
        finished(
          programId: 'p',
          summary: WorkoutSummary(
            duration: const Duration(minutes: 52),
            volumeKg: 12400,
            setCount: 18,
            exerciseCount: 6,
            programWeek: 3,
            previous: (
              startedAt: DateTime(2026, 11, 6, 18),
              duration: const Duration(minutes: 56),
              volumeKg: 11700,
              setCount: 18,
              exerciseCount: 5,
            ),
            muscleSets: const {Muscle.pec: 10, Muscle.triceps: 6},
          ),
        ),
        programs: const [program],
      );
      expect(find.text('Push Pull Legs · week 3'), findsOneWidget);
      // Each change with the day it compares with, under its number.
      expect(find.text('−4 min vs Fri, Nov 6'), findsOneWidget);
      expect(find.text('+1 vs Fri, Nov 6'), findsOneWidget);
      expect(find.text('same as Fri, Nov 6'), findsOneWidget);
      expect(find.text('10 sets'), findsOneWidget);
      expect(find.text('6 sets'), findsOneWidget);
      expect(find.text('Save as program'), findsNothing);
    });

    testWidgets('an hour or more reads in hours, records name their '
        'exercises; no change without a last workout', (tester) async {
      await pump(
        tester,
        finished(
          summary: const WorkoutSummary(
            duration: Duration(minutes: 72),
            volumeKg: 12400,
            setCount: 18,
            exerciseCount: 6,
            records: [
              SummaryRecord(
                exerciseId: 'leg_press',
                name: 'Leg Press',
                set: WorkoutSet(weightKg: 140, reps: 8),
                loggingType: LoggingType.weightReps,
                kinds: [RecordKind.heaviestWeight],
                gain: (kind: RecordKind.heaviestWeight, amount: 5),
              ),
            ],
          ),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == '1 h 12 min',
        ),
        findsOneWidget,
      );
      expect(find.text('Leg Press'), findsWidgets);
      expect(find.textContaining(' vs '), findsNothing);
    });

    testWidgets('a changed program day asks before saving the changes', (
      tester,
    ) async {
      await pump(
        tester,
        finished(programId: 'p', dayChanges: const []),
        programs: const [program],
      );
      when(() => cubit.updateProgramDay()).thenAnswer((_) async {});
      await tester.tap(find.text('Save changes to Push'));
      await tester.pumpAndSettle();
      expect(find.text('Update Push?'), findsOneWidget);
      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      verify(() => cubit.updateProgramDay()).called(1);
    });

    testWidgets('no record says how close the best came', (tester) async {
      await pump(
        tester,
        finished(
          summary: const WorkoutSummary(
            duration: Duration(minutes: 52),
            volumeKg: 12400,
            setCount: 18,
            exerciseCount: 6,
            closest: (name: 'Bench Press', kg: 2.5),
          ),
        ),
      );
      expect(
        find.text(
          'No new records this time. Bench Press was 2.5 kg off your best.',
        ),
        findsOneWidget,
      );
    });
  });
}
