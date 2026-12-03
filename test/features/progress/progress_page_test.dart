import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/featured_card.dart';
import 'package:get_workout/core/widgets/volume_band.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/body/presentation/body_list_cubit.dart';
import 'package:get_workout/features/cardio/domain/cardio_session.dart';
import 'package:get_workout/features/cardio/domain/cardio_type.dart';
import 'package:get_workout/features/cardio/domain/cardio_week.dart';
import 'package:get_workout/features/cardio/presentation/cardio_list_cubit.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_cubit.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/progress/domain/body_snapshot.dart';
import 'package:get_workout/features/progress/domain/measurement_prompt.dart';
import 'package:get_workout/features/progress/domain/progress_usecases.dart';
import 'package:get_workout/features/progress/presentation/measurement_prompt_cubit.dart';
import 'package:get_workout/features/progress/presentation/progress_body_cubit.dart';
import 'package:get_workout/features/progress/presentation/progress_page.dart';
import 'package:get_workout/features/progress/presentation/progress_strength_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/steps/domain/steps.dart';
import 'package:get_workout/features/today/presentation/today_steps_cubit.dart';
import 'package:get_workout/features/today/presentation/today_volume_cubit.dart';
import 'package:get_workout/features/today/presentation/today_week_cubit.dart';
import 'package:get_workout/features/volume/domain/weekly_volume.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../programs/fixtures.dart';

class _BodyListCubit extends MockCubit<BodyListState>
    implements BodyListCubit {}

class _BodyCubit extends MockCubit<ProgressBodyState>
    implements ProgressBodyCubit {}

class _PromptCubit extends MockCubit<MeasurementPrompt?>
    implements MeasurementPromptCubit {}

class _WeekCubit extends MockCubit<TodayWeekState> implements TodayWeekCubit {}

class _VolumeCubit extends MockCubit<TodayVolumeState>
    implements TodayVolumeCubit {}

class _StrengthCubit extends MockCubit<ProgressStrengthState>
    implements ProgressStrengthCubit {}

class _CardioCubit extends MockCubit<CardioListState>
    implements CardioListCubit {}

class _StepsCubit extends MockCubit<TodayStepsState>
    implements TodayStepsCubit {}

class _ProgramListCubit extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class _SettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class _ProfileCubit extends MockCubit<ProfileState> implements ProfileCubit {}

class _EntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  // Friday 13 November 2026, in a week from Monday 9.
  final friday = CalendarDate(2026, 11, 13);
  final monday = CalendarDate(2026, 11, 9);
  final days = [for (var i = 0; i < 7; i++) monday.addDays(i)];
  final bench = move('bench', name: 'Bench Press');
  final weighed = ProgressBodyState(
    status: BodyListStatus.ready,
    snapshot: BodySnapshot(
      latest: (date: DateTime(2026, 11, 13), kg: 82.4),
      weights: [
        (date: DateTime(2026, 11, 8), kg: 82.8),
        (date: DateTime(2026, 11, 13), kg: 82.4),
      ],
      latestBodyFat: (date: DateTime(2026, 11, 1), percent: 19.5),
    ),
  );
  WeekVolume volumeOf(int sets) => WeekVolume(monday, [
    VolumeEntry(
      workoutId: 'w1',
      workoutName: 'Push',
      startedAt: DateTime(2026, 11, 9, 18),
      exerciseId: 'bench',
      exerciseName: 'Bench Press',
      sets: sets,
      muscles: (main: const [Muscle.pec], secondary: const []),
    ),
  ]);
  final run = CardioSession(
    type: CardioType.values.first,
    date: DateTime(2026, 11, 10, 7),
    duration: const Duration(minutes: 74),
    distanceKm: 23.6,
  );

  late _BodyCubit body;
  late _ProfileCubit profile;
  late _PromptCubit prompt;
  late _VolumeCubit volume;
  late _StrengthCubit strength;
  late _CardioCubit cardio;
  late _StepsCubit steps;
  late _ProgramListCubit programs;

  setUp(() {
    final bodyList = _BodyListCubit();
    when(() => bodyList.state).thenReturn(const BodyListState());
    body = _BodyCubit();
    profile = _ProfileCubit();
    when(() => profile.state).thenReturn(const ProfileState());
    when(() => body.state).thenReturn(weighed);
    prompt = _PromptCubit();
    when(() => prompt.state).thenReturn(null);
    when(prompt.dismiss).thenAnswer((_) async {});
    final week = _WeekCubit();
    when(() => week.state).thenReturn(
      TodayWeekState(today: friday, days: days, status: TodayWeekStatus.ready),
    );
    volume = _VolumeCubit();
    when(() => volume.state).thenReturn(
      TodayVolumeState(
        weekStart: monday,
        status: TodayVolumeStatus.ready,
        week: volumeOf(12),
      ),
    );
    strength = _StrengthCubit();
    when(() => strength.state).thenReturn(
      ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: const StrengthHighlight(
          exerciseId: 'bench',
          e1rmKg: 104,
          change: (kg: 3, weeks: 8),
          trend: [101, 104],
        ),
        exercise: bench,
        trained: true,
      ),
    );
    cardio = _CardioCubit();
    when(() => cardio.firstWeekday).thenReturn(DateTime.monday);
    when(() => cardio.state).thenReturn(
      CardioListState(
        status: CardioListStatus.ready,
        sessions: [run],
        chart: [
          CardioWeek(DateTime(2026, 11, 9), [run, run]),
        ],
      ),
    );
    steps = _StepsCubit();
    when(() => steps.state).thenReturn(
      const TodayStepsState(
        status: TodayStepsStatus.ready,
        progress: StepGoalProgress(steps: 6240, goal: 10000),
      ),
    );
    when(() => steps.load(any())).thenAnswer((_) async {});
    programs = _ProgramListCubit();
    when(() => programs.state)
        .thenReturn(const ProgramListState(status: ProgramListStatus.ready));
    when(programs.refreshNow).thenReturn(null);
    sl
      ..registerSingleton<BodyListCubit>(bodyList)
      ..registerSingleton<CardioListCubit>(cardio)
      ..registerSingleton<ProgramListCubit>(programs)
      ..registerFactory<ProgressBodyCubit>(() => body)
      ..registerFactory<MeasurementPromptCubit>(() => prompt)
      ..registerFactoryParam<TodayWeekCubit, int, void>((_, _) => week)
      ..registerFactoryParam<TodayVolumeCubit, int, void>((_, _) => volume)
      ..registerFactory<ProgressStrengthCubit>(() => strength)
      ..registerFactory<TodayStepsCubit>(() => steps);
  });

  tearDown(sl.reset);

  /// Progress at its route, every other route showing its location.
  Future<void> pumpProgress(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1200, 4800)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final settings = _SettingsCubit();
    when(() => settings.state)
        .thenReturn(SettingsState(UserSettings.defaultsFor(null)));
    final entitlement = _EntitlementCubit();
    when(() => entitlement.state).thenReturn(const EntitlementUnknown());
    Widget location(BuildContext _, GoRouterState state) =>
        Text('at ${state.uri.path}');
    final router = GoRouter(
      initialLocation: '/progress',
      routes: [
        GoRoute(path: '/progress', builder: (_, _) => const ProgressPage()),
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
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<ProfileCubit>.value(value: profile),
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

  ForgePalette colors(WidgetTester tester) =>
      ForgeStyle.of(tester.element(find.byType(StatTile).first)).colors;

  final bodyCard = find.widgetWithText(SectionCard, 'Body');

  testWidgets('every area as its card, as the board draws them', (
    tester,
  ) async {
    await pumpProgress(tester);

    // The change over the line's weeks beside the weight, the body fat
    // with its date under it.
    expect(find.textContaining('82.4 kg'), findsOneWidget);
    expect(find.textContaining('−0.4 kg in 1 week'), findsOneWidget);
    expect(find.text('19.5 % body fat · Nov 1'), findsOneWidget);
    // The line's first and last weight and date.
    final bodyLine = find.descendant(
      of: bodyCard,
      matching: find.byType(TrendLine),
    );
    expect(bodyLine, findsOneWidget);
    for (final label in ['82.8', '82.4', 'Nov 8', 'Nov 13']) {
      expect(
        find.descendant(of: bodyLine, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('Nov 9–15'), findsOneWidget);
    // The week's total, and the most trained muscle's band.
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('12 sets'), findsNWidgets(2));
    expect(find.byType(VolumeBand), findsOneWidget);
    // The band's colours keyed, with how many muscles are in each.
    expect(find.text('Under 10 · 0'), findsOneWidget);
    expect(find.text('10–20 · 1'), findsOneWidget);
    expect(find.text('Over 20 · 0'), findsOneWidget);
    // Strength and Cardio as StatTiles: the figure, its unit apart.
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.widgetWithText(StatTile, '104'), findsOneWidget);
    // A stronger lift is good: the change line in success.
    expect(
      tester.widget<Text>(find.text('+3 in 8 weeks')).style?.color,
      colors(tester).success,
    );
    // The e1RM's line beside it, the week's minutes per day beside cardio.
    expect(
      find.descendant(
        of: find.widgetWithText(StatTile, '104'),
        matching: find.byType(TrendLine),
      ),
      findsOneWidget,
    );
    expect(find.byType(DayBars), findsOneWidget);
    expect(find.text('this week'), findsOneWidget);
    expect(find.widgetWithText(StatTile, '47.2'), findsOneWidget);
    expect(find.text('2 sessions · 148 min'), findsOneWidget);
    expect(find.text('6,240 / 10,000'), findsOneWidget);
    expect(find.byType(TipBanner), findsNothing);

    await tester.tap(find.textContaining('82.4 kg'));
    await tester.pumpAndSettle();
    expect(find.text('at /progress/body'), findsOneWidget);
  });

  for (final (card, path) in [
    ('Calendar', '/progress/calendar'),
    ('10', '/progress/calendar'),
    ('Weekly volume', '/progress/volume'),
    ('Strength', '/progress/strength'),
    ('Cardio', '/progress/cardio'),
    ('Steps', '/progress/steps'),
  ]) {
    testWidgets('$card opens $path', (tester) async {
      await pumpProgress(tester);

      await tester.tap(find.text(card));
      await tester.pumpAndSettle();
      expect(find.text('at $path'), findsOneWidget);
    });
  }

  testWidgets('weekly volume against the active program\'s week', (
    tester,
  ) async {
    when(() => programs.state).thenReturn(
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: [program(id: 'p1')],
        active: ActiveProgram(
          programId: 'p1',
          schedule: const {1: 0, 5: 1},
          nextDayIndex: 0,
          nextDate: friday,
          startedAt: DateTime(2026, 11, 2),
        ),
      ),
    );
    when(() => volume.state).thenReturn(
      TodayVolumeState(
        weekStart: monday,
        status: TodayVolumeStatus.ready,
        week: volumeOf(6),
      ),
    );
    await pumpProgress(tester);

    expect(find.text('6 of 12 planned sets'), findsOneWidget);
    expect(find.byType(Progress), findsNWidgets(2));
  });

  testWidgets('one weigh-in has no trend until the second', (tester) async {
    when(() => body.state).thenReturn(
      ProgressBodyState(
        status: BodyListStatus.ready,
        snapshot: BodySnapshot(
          latest: (date: DateTime(2026, 11, 13), kg: 82.4),
          weights: [(date: DateTime(2026, 11, 13), kg: 82.4)],
        ),
      ),
    );
    await pumpProgress(tester);

    expect(
      find.descendant(of: bodyCard, matching: find.byType(TrendLine)),
      findsNothing,
    );
    expect(find.text('82.4 kg'), findsOneWidget);
    expect(find.textContaining('kg in'), findsNothing);
    expect(find.text('Log weight'), findsOneWidget);
  });

  testWidgets('a body list that failed keeps the buttons and retries', (
    tester,
  ) async {
    when(() => body.state)
        .thenReturn(const ProgressBodyState(status: BodyListStatus.failure));
    when(body.retry).thenReturn(null);
    await pumpProgress(tester);

    expect(find.text('Couldn\'t load your entries'), findsOneWidget);
    expect(find.text('Log weight'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(body.retry).called(1);
  });

  group('the Body card is a white card in every state', () {
    Finder inCard(Finder finder) =>
        find.descendant(of: bodyCard, matching: finder);

    testWidgets('loading: the card\'s loading form, no buttons', (
      tester,
    ) async {
      when(() => body.state)
          .thenReturn(const ProgressBodyState(status: BodyListStatus.loading));
      await pumpProgress(tester);

      expect(inCard(find.byType(SkeletonBar)), findsWidgets);
      expect(inCard(find.byType(ForgeButton)), findsNothing);
      expect(find.byType(FeaturedCard), findsNothing);
    });

    testWidgets('failure: the error with Retry, the two buttons under it', (
      tester,
    ) async {
      when(() => body.state)
          .thenReturn(const ProgressBodyState(status: BodyListStatus.failure));
      await pumpProgress(tester);

      final message = tester.getRect(
        inCard(find.text("Couldn't load your entries")),
      );
      expect(inCard(find.text('Retry')), findsOneWidget);
      for (final label in ['Log weight', 'Measurement day']) {
        expect(
          tester.getRect(inCard(find.text(label))).top,
          greaterThan(message.bottom),
        );
      }
    });

    testWidgets('no weigh-in: a 20px title, the line, the two buttons', (
      tester,
    ) async {
      when(() => body.state)
          .thenReturn(const ProgressBodyState(status: BodyListStatus.ready));
      await pumpProgress(tester);

      final title = tester.widget<Text>(inCard(find.text('No weigh-ins yet')));
      expect(
        (title.style!.fontSize, title.style!.fontWeight),
        (20, FontWeight.w600),
      );
      expect(
        inCard(find.text('Log your weight to start the trend')),
        findsOneWidget,
      );
      expect(inCard(find.byType(ForgeButton)), findsNWidgets(2));
    });

    testWidgets('one weigh-in: the figure alone, no tag and no chart', (
      tester,
    ) async {
      when(() => body.state).thenReturn(
        ProgressBodyState(
          status: BodyListStatus.ready,
          snapshot: BodySnapshot(
            latest: (date: DateTime(2026, 11, 13), kg: 82.4),
            weights: [(date: DateTime(2026, 11, 13), kg: 82.4)],
          ),
        ),
      );
      await pumpProgress(tester);

      expect(inCard(find.text('82.4 kg')), findsOneWidget);
      expect(inCard(find.textContaining(' in ')), findsNothing);
      expect(inCard(find.byType(TrendLine)), findsNothing);
    });

    testWidgets('the weight is a 34px figure, its unit 15px muted', (
      tester,
    ) async {
      await pumpProgress(tester);

      final figure = tester.widget<Text>(inCard(find.text('82.4 kg')));
      final root = figure.textSpan! as TextSpan;
      expect(
        (figure.style!.fontSize, figure.style!.fontWeight, root.text),
        (34, FontWeight.w600, '82.4'),
      );
      final unit = root.children!.single as TextSpan;
      expect(
        (unit.text, unit.style!.fontSize, unit.style!.fontWeight),
        (' kg', 15, FontWeight.w500),
      );
      expect(unit.style!.color, colors(tester).inkMuted);
    });

    // The weight went 82.8 to 82.4 kg.
    for (final (target, tone) in [
      (80.0, 'success'),
      (85.0, 'danger'),
      (null, 'neutral'),
    ]) {
      testWidgets('the change is $tone with a target of $target', (
        tester,
      ) async {
        when(() => profile.state).thenReturn(
          ProfileState(
            status: ProfileStatus.loaded,
            profile: UserProfile(targetWeightKg: target),
          ),
        );
        await pumpProgress(tester);

        final palette = colors(tester);
        final tag = find.text('−0.4 kg in 1 week');
        expect(tester.widget<Text>(tag).style!.color, switch (tone) {
          'success' => palette.success,
          'danger' => palette.danger,
          _ => palette.inkMuted,
        });
        final fill =
            tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: tag,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(fill.color, switch (tone) {
          'success' => Color.lerp(palette.surface, palette.success, 0.14),
          'danger' => Color.lerp(palette.surface, palette.danger, 0.14),
          _ => palette.surfaceSunken,
        });
      });
    }
  });

  testWidgets('new user: each card says when it fills', (tester) async {
    when(() => body.state)
        .thenReturn(const ProgressBodyState(status: BodyListStatus.ready));
    when(() => volume.state).thenReturn(
      TodayVolumeState(
        weekStart: monday,
        status: TodayVolumeStatus.ready,
        week: WeekVolume(monday, const []),
      ),
    );
    when(() => strength.state).thenReturn(
      const ProgressStrengthState(status: ProgressStrengthStatus.ready),
    );
    when(() => cardio.state)
        .thenReturn(const CardioListState(status: CardioListStatus.ready));
    when(() => steps.state)
        .thenReturn(const TodayStepsState(status: TodayStepsStatus.setUp));
    await pumpProgress(tester);

    expect(find.text('No weigh-ins yet'), findsOneWidget);
    expect(find.text('Log your weight to start the trend'), findsOneWidget);
    expect(find.text('No sets this week.'), findsOneWidget);
    expect(find.text('Finish a workout to see your e1RM.'), findsOneWidget);
    expect(find.text('Log a session or connect a health app.'), findsOneWidget);
    expect(find.textContaining('to count your steps.'), findsOneWidget);
    expect(find.textContaining('Connect ', findRichText: true), findsWidgets);
  });

  testWidgets('a drop keeps its minus; trained without an e1RM says how', (
    tester,
  ) async {
    when(() => strength.state).thenReturn(
      ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: const StrengthHighlight(
          exerciseId: 'bench',
          e1rmKg: 100,
          change: (kg: -1, weeks: 8),
        ),
        exercise: bench,
        trained: true,
      ),
    );
    await pumpProgress(tester);
    expect(
      tester.widget<Text>(find.text('−1 in 8 weeks')).style?.color,
      colors(tester).danger,
    );

    when(() => strength.state).thenReturn(
      const ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        trained: true,
      ),
    );
    await pumpProgress(tester);
    expect(
      find.text('Log a set with weight and reps to see your e1RM.'),
      findsOneWidget,
    );
  });

  testWidgets('the exercise line opens the pick sheet, the rest the list', (
    tester,
  ) async {
    when(() => strength.state).thenReturn(
      ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: const StrengthHighlight(
          exerciseId: 'bench',
          e1rmKg: 104,
          change: (kg: 3, weeks: 8),
        ),
        exercise: bench,
        trained: true,
        choices: [StrengthChoice(exercise: bench, sessions: 3)],
      ),
    );
    await pumpProgress(tester);

    expect(
      find.bySemanticsLabel(RegExp('Change exercise, Bench Press')),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Bench Press'),
                  matching: find.byType(InkWell),
                )
                .first,
          )
          .height,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('Show on Strength card'), findsOneWidget);
    expect(find.text('at /progress/strength'), findsNothing);
  });

  testWidgets('with no choices the exercise is a plain, untappable line', (
    tester,
  ) async {
    await pumpProgress(tester);

    expect(find.bySemanticsLabel(RegExp('Change exercise')), findsNothing);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('at /progress/strength'), findsOneWidget);
  });

  testWidgets('no sessions this week, though some before', (tester) async {
    when(() => cardio.state).thenReturn(
      CardioListState(
        status: CardioListStatus.ready,
        sessions: [run],
        chart: [CardioWeek(DateTime(2026, 11, 9), const [])],
      ),
    );
    await pumpProgress(tester);
    expect(find.text('No sessions this week.'), findsOneWidget);
  });

  testWidgets('no steps card without a health store', (tester) async {
    when(
      () => steps.state,
    ).thenReturn(const TodayStepsState(status: TodayStepsStatus.unavailable));
    await pumpProgress(tester);
    expect(find.text('Steps'), findsNothing);
  });

  testWidgets('the measurement prompt starts the day, and swipes away', (
    tester,
  ) async {
    when(() => prompt.state).thenReturn(
      MeasurementPrompt(
        date: CalendarDate(2026, 11, 15),
        today: false,
        lastPhotos: (date: DateTime(2026, 11, 1), poses: PhotoPose.values),
      ),
    );
    await pumpProgress(tester);

    expect(find.text('Measurement day on Sunday'), findsOneWidget);
    expect(
      find.text('Last photos Sun, Nov 1 · Front, Right side, Left side, Back'),
      findsOneWidget,
    );
    await tester.drag(find.byType(TipBanner), const Offset(-1000, 0));
    await tester.pumpAndSettle();
    verify(prompt.dismiss).called(1);
  });

  testWidgets('on the day itself, with no photos yet', (tester) async {
    when(() => prompt.state).thenReturn(
      MeasurementPrompt(date: CalendarDate(2026, 11, 15), today: true),
    );
    await pumpProgress(tester);
    expect(find.text('Measurement day today'), findsOneWidget);
    expect(find.text('No progress photos yet'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('at /progress/body/measure'), findsOneWidget);
  });
}
