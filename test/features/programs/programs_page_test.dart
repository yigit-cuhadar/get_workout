import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/featured_card.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/domain/program_schedule.dart';
import 'package:get_workout/features/programs/presentation/premium_prompt.dart';
import 'package:get_workout/features/programs/presentation/program_detail_cubit.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/programs/presentation/programs_page.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../workout/fixtures.dart' as workouts;
import 'fixtures.dart';

class _ListCubit extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class _DetailCubit extends MockCubit<ProgramDetailState>
    implements ProgramDetailCubit {}

class _CatalogueCubit extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

class _ModelCubit extends MockCubit<BodyModelState> implements BodyModelCubit {}

class _WorkoutCubit extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

class _SettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class _EntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  // Wednesday 11 November 2026, in a week from Monday 9.
  final today = CalendarDate(2026, 11, 11);
  final upperLower = program(id: 'p1', lengthWeeks: 8);
  final arms = program(id: 'p2', name: 'Arms');
  final active = ActiveProgram(
    programId: 'p1',
    schedule: const {1: 0, 4: 1},
    nextDayIndex: 1,
    nextDate: CalendarDate(2026, 11, 12),
    startedAt: DateTime(2026, 11, 2),
  );

  late _ListCubit list;
  late _DetailCubit detail;
  late int paywalls;

  ProgramListState ready({
    List<Program>? programs,
    ActiveProgram? activeProgram,
    List<PlannedDay> weekPlan = const [],
    bool finished = false,
    int? workoutCount,
    PlannedDay? missed,
    bool? premium = true,
  }) => ProgramListState(
    status: ProgramListStatus.ready,
    programs: programs ?? [arms, upperLower],
    active: activeProgram,
    weekPlan: weekPlan,
    finished: finished,
    workoutCount: workoutCount,
    today: today,
    week: activeProgram == null ? null : 2,
    nextDate: finished || activeProgram == null
        ? null
        : CalendarDate(2026, 11, 12),
    missed: missed,
    moveDate: missed == null ? null : CalendarDate(2026, 11, 16),
    premium: premium,
  );

  setUp(() {
    paywalls = 0;
    list = _ListCubit();
    detail = _DetailCubit();
    when(() => detail.state).thenReturn(const ProgramDetailState());
    when(() => detail.stop()).thenAnswer((_) async {});
    when(() => detail.start(any())).thenAnswer((_) async {});
    when(() => detail.duplicate(any())).thenAnswer((_) async {});
    when(list.refreshNow).thenReturn(null);
    when(() => list.requireProgramSlot(any())).thenAnswer((_) async => true);
    sl
      ..registerSingleton<ProgramListCubit>(list)
      ..registerSingleton(
        PremiumPrompt((_) async {
          paywalls++;
          return false;
        }),
      )
      ..registerFactoryParam<ProgramDetailCubit, String, void>(
        (_, _) => detail,
      );
  });

  tearDown(sl.reset);

  Future<void> pump(
    WidgetTester tester,
    ProgramListState state, {
    ActiveWorkoutState running = const ActiveWorkoutState(
      status: WorkoutStatus.none,
    ),
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 4800)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    when(() => list.state).thenReturn(state);
    final catalogue = _CatalogueCubit();
    when(() => catalogue.state).thenReturn(const CatalogueLoading());
    final model = _ModelCubit();
    when(() => model.state).thenReturn(const BodyModelLoading());
    when(model.load).thenAnswer((_) async {});
    final workout = _WorkoutCubit();
    when(() => workout.state).thenReturn(running);
    final settings = _SettingsCubit();
    when(() => settings.state)
        .thenReturn(SettingsState(UserSettings.defaultsFor(null)));
    final entitlement = _EntitlementCubit();
    when(() => entitlement.state).thenReturn(const EntitlementUnknown());
    Widget location(BuildContext _, GoRouterState state) =>
        Text('at ${state.uri.path}');
    final router = GoRouter(
      initialLocation: '/programs',
      routes: [
        GoRoute(path: '/programs', builder: (_, _) => const ProgramsPage()),
        GoRoute(
          path: '/:a',
          builder: location,
          routes: [
            GoRoute(
              path: ':b',
              builder: location,
              routes: [GoRoute(path: ':c', builder: location)],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ExerciseCatalogueCubit>.value(value: catalogue),
          BlocProvider<BodyModelCubit>.value(value: model),
          BlocProvider<ActiveWorkoutCubit>.value(value: workout),
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<EntitlementCubit>.value(value: entitlement),
        ],
        child: MaterialApp.router(
          theme: AppPreset.slate.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  // The weekly sets card shimmers while it loads, which never settles.
  // A route change lands a frame after the tap, then its transition runs.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the active program\'s band: its week and days, no Start', (
    tester,
  ) async {
    await pump(
      tester,
      ready(
        activeProgram: active,
        weekPlan: [
          PlannedDay(
            date: CalendarDate(2026, 11, 9),
            dayIndex: 0,
            status: PlannedStatus.done,
          ),
          PlannedDay(
            date: CalendarDate(2026, 11, 12),
            dayIndex: 1,
            status: PlannedStatus.planned,
          ),
        ],
      ),
    );

    // The week over a bar with a part per week, this one filled by its
    // days done.
    expect(find.text('Active program'), findsOneWidget);
    expect(find.text('Week 2 of 8'), findsOneWidget);
    expect(find.text('1 of 2 days this week'), findsOneWidget);
    final bar = tester.widget<Progress>(find.byType(Progress));
    expect(bar.segments, 8);
    expect(bar.value, closeTo((1 + 1 / 2) / 8, 1e-9));
    // Today starts the day; Programs shows the plan.
    expect(find.text('Start Lower'), findsNothing);
    expect(find.text('Start empty workout'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    // The program page holds the weekly sets.
    expect(find.text('Weekly sets in this program'), findsNothing);
    expect(find.text('Other programs'), findsOneWidget);
    expect(find.text('Arms'), findsOneWidget);
  });

  testWidgets('a tap on the band opens the program, with no chevron', (
    tester,
  ) async {
    await pump(tester, ready(activeProgram: active));

    final band = find.byType(FeaturedCard);
    expect(
      find.descendant(
        of: band,
        matching: find.byWidgetPredicate(
          (w) => w is ForgeIcon && w.icon == ForgeIcons.chevronRight,
        ),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Week 2 of 8'));
    await settle(tester);
    expect(find.text('at /programs/p1'), findsOneWidget);
  });

  group('a workout in progress', () {
    final week = ready(
      activeProgram: active,
      weekPlan: [
        PlannedDay(
          date: CalendarDate(2026, 11, 12),
          dayIndex: 1,
          status: PlannedStatus.planned,
        ),
      ],
    );
    ActiveWorkoutState runningOf({String? programId}) => ActiveWorkoutState(
      status: WorkoutStatus.active,
      workout: workouts.workout(
        'w1',
        [
          workouts.exercise('c', [workouts.lift(80, 8)]),
        ],
        startedAt: DateTime.now().subtract(const Duration(minutes: 23)),
        programId: programId,
        dayIndex: 1,
      ),
    );

    testWidgets('of its day says so on its row; Resume opens it', (
      tester,
    ) async {
      await pump(tester, week, running: runningOf(programId: 'p1'));

      expect(find.text('In progress · 23 min'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
      await tester.tap(find.text('Resume'));
      await settle(tester);
      expect(find.text('at /workout'), findsOneWidget);
    });

    testWidgets('of its day opens on a tap on the row', (tester) async {
      await pump(tester, week, running: runningOf(programId: 'p1'));

      await tester.tap(find.text('In progress · 23 min'));
      await settle(tester);
      expect(find.text('at /workout'), findsOneWidget);
    });

    testWidgets('without a program leaves the band as it is', (tester) async {
      await pump(tester, week, running: runningOf());

      expect(find.textContaining('In progress'), findsNothing);
      expect(find.text('Resume'), findsNothing);
      expect(find.text('Next'), findsOneWidget);
    });
  });

  testWidgets('a missed day is its row alone; Today asks about it', (
    tester,
  ) async {
    final missed = PlannedDay(
      date: CalendarDate(2026, 11, 9),
      dayIndex: 1,
      status: PlannedStatus.missed,
    );
    await pump(
      tester,
      ready(activeProgram: active, weekPlan: [missed], missed: missed),
    );

    expect(find.text('Start Lower'), findsNothing);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Do it today'), findsNothing);
    expect(find.text('Move to Monday'), findsNothing);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('⋯ › Stop program asks first, then stops', (tester) async {
    await pump(tester, ready(activeProgram: active));

    await tester.tap(find.bySemanticsLabel('Program options'));
    await settle(tester);
    expect(find.text('Open program'), findsOneWidget);
    expect(find.text('Change days'), findsOneWidget);
    expect(find.text('Duplicate'), findsOneWidget);

    await tester.tap(find.text('Stop program'));
    await settle(tester);
    expect(find.text('Stop this program?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    verifyNever(() => detail.stop());

    await tester.tap(find.bySemanticsLabel('Program options'));
    await settle(tester);
    await tester.tap(find.text('Stop program'));
    await settle(tester);
    await tester.tap(find.text('Stop program').last);
    await settle(tester);
    verify(() => detail.stop()).called(1);
  });

  testWidgets('a failed stop says so', (tester) async {
    whenListen(
      detail,
      Stream.fromIterable(const [
        ProgramDetailState(status: ProgramDetailStatus.working),
        ProgramDetailState(
          status: ProgramDetailStatus.failed,
          failure: UnknownFailure('refused'),
          action: ProgramDetailAction.stop,
        ),
      ]),
      initialState: const ProgramDetailState(),
    );
    await pump(tester, ready(activeProgram: active));
    await tester.pump();

    expect(find.text("Couldn't stop the program. Try again."), findsOneWidget);
  });

  /// The user is at the free limit: the paywall opens when asked.
  void atLimit() => when(() => list.requireProgramSlot(any())).thenAnswer(
    (call) => (call.positionalArguments.first as Future<bool> Function())(),
  );

  testWidgets('a free user sees the count on New program, tagged at the '
      'limit, and gets the paywall instead of the builder', (tester) async {
    atLimit();
    final three = [upperLower, arms, program(id: 'p3', name: 'Legs')];
    await pump(tester, ready(programs: three, premium: false));

    expect(find.text('3 of 3 programs'), findsOneWidget);
    expect(find.widgetWithText(ForgeTag, 'Premium'), findsOneWidget);

    await tester.tap(find.text('New program'));
    await settle(tester);
    expect(paywalls, 1);
    expect(find.text('at /programs/new'), findsNothing);
  });

  testWidgets('a free user under the limit sees the count and no tag', (
    tester,
  ) async {
    await pump(tester, ready(premium: false));

    expect(find.text('2 of 3 programs'), findsOneWidget);
    expect(find.widgetWithText(ForgeTag, 'Premium'), findsNothing);
  });

  testWidgets('over the limit a notice says all programs stay', (tester) async {
    final five = [
      for (var i = 0; i < 5; i++) program(id: 'q$i', name: 'Program $i'),
    ];
    await pump(tester, ready(programs: five, premium: false));

    expect(
      find.text(
        'Free includes 3 programs. You have 5: they all stay, and you can '
        'add new ones once you have fewer than 3, or with Premium.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('at the program limit ⋯ › Duplicate opens the paywall and '
      'copies nothing', (tester) async {
    atLimit();
    final three = [upperLower, arms, program(id: 'p3', name: 'Legs')];
    await pump(
      tester,
      ready(programs: three, activeProgram: active, premium: false),
    );

    await tester.tap(find.bySemanticsLabel('Program options'));
    await settle(tester);
    await tester.tap(find.text('Duplicate'));
    await settle(tester);

    expect(paywalls, 1);
    verifyNever(() => detail.duplicate(any()));
  });

  testWidgets('⋯ › Duplicate opens the copy', (tester) async {
    whenListen(
      detail,
      Stream.fromIterable(const [
        ProgramDetailState(
          status: ProgramDetailStatus.duplicated,
          copyId: 'p3',
        ),
      ]),
      initialState: const ProgramDetailState(),
    );
    await pump(tester, ready(activeProgram: active));
    await settle(tester);

    expect(find.text('at /programs/p3'), findsOneWidget);
  });

  testWidgets('a finished program counts its workouts and runs again', (
    tester,
  ) async {
    await pump(
      tester,
      ready(activeProgram: active, finished: true, workoutCount: 24),
    );

    expect(find.text('Finished · 8 of 8 weeks'), findsOneWidget);
    expect(find.text('24 workouts'), findsOneWidget);
    expect(find.text('New program'), findsNWidgets(2));
    expect(find.text('Weekly sets in this program'), findsNothing);

    await tester.tap(find.text('Run it again'));
    // The sheet rises in the frames after it opens.
    await settle(tester);
    await settle(tester);
    expect(find.text('Training days'), findsOneWidget);
    await tester.tap(find.text('Start program'));
    await settle(tester);
    verify(() => detail.start(const {1: 0, 4: 1})).called(1);
  });

  testWidgets('a locked Premium copy keeps its band with the notice', (
    tester,
  ) async {
    final copy = program(id: 'p1', lengthWeeks: 8, premium: true);
    await pump(
      tester,
      ready(programs: [arms, copy], activeProgram: active, premium: false),
    );

    expect(find.text('Week 2 of 8'), findsOneWidget);
    expect(find.text('Premium has ended'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Program options'));
    await settle(tester);
    expect(find.text('Open program'), findsOneWidget);
    expect(find.text('Change days'), findsNothing);
    await tester.tapAt(Offset.zero);
    await settle(tester);
    await tester.tap(find.text('See Premium'));
    expect(paywalls, 1);
  });

  testWidgets(
    'without an active program the prompt has no action; the row leads to the catalogue',
    (tester) async {
      await pump(tester, ready());

      expect(find.text('No active program'), findsOneWidget);
      expect(find.text('Your programs'), findsOneWidget);
      expect(find.text('See ready-made programs'), findsNothing);
      await tester.tap(find.text('Ready-made programs'));
      await settle(tester);
      expect(find.text('at /programs/catalogue'), findsOneWidget);
    },
  );

  testWidgets('without any program it says so', (tester) async {
    await pump(tester, ready(programs: const []));

    expect(find.text('No programs yet'), findsOneWidget);
    expect(find.text('Your programs'), findsNothing);
  });

  testWidgets('a failed load offers Retry', (tester) async {
    when(list.retry).thenReturn(null);
    await pump(
      tester,
      const ProgramListState(status: ProgramListStatus.failure),
    );

    expect(find.text("Couldn't load your programs."), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(list.retry).called(1);
  });
}
