import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/volume_band.dart';
import 'package:get_workout/core/widgets/volume_model.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/volume/domain/weekly_volume.dart';
import 'package:get_workout/features/volume/presentation/volume_cubit.dart';
import 'package:get_workout/features/volume/presentation/volume_page.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';

class _VolumeCubit extends MockCubit<VolumeState> implements VolumeCubit {}

class _CatalogueCubit extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

class _ModelCubit extends MockCubit<BodyModelState> implements BodyModelCubit {}

class _EntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

class _SettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

void main() {
  final monday = CalendarDate(2026, 11, 9);
  final before = CalendarDate(2026, 11, 2);
  WeekVolume weekOf(CalendarDate start, int sets) => WeekVolume(start, [
    if (sets > 0)
      VolumeEntry(
        workoutId: 'w1',
        workoutName: 'Push',
        startedAt: start
            .addDays(4)
            .toLocalDateTime()
            .add(const Duration(hours: 18)),
        exerciseId: 'bench',
        exerciseName: 'Bench Press',
        sets: sets,
        muscles: (main: const [Muscle.pec], secondary: const []),
      ),
  ]);

  /// The [trendWeeks] weeks ending with [last], sets only in that one.
  List<WeekVolume> trendTo(CalendarDate last, int sets) => [
    for (var i = trendWeeks - 1; i >= 0; i--)
      weekOf(last.addDays(-7 * i), i == 0 ? sets : 0),
  ];

  late _VolumeCubit volume;

  /// What is behind a lock; an unlocked [LockedContent] is its child alone.
  final lockedContent = find.byWidgetPredicate(
    (widget) => widget is LockedContent && widget.locked,
  );
  late RecordingTelemetry telemetry;

  setUp(() {
    volume = _VolumeCubit();
    telemetry = RecordingTelemetry();
    sl.registerFactoryParam<VolumeCubit, int, void>((_, _) => volume);
  });

  tearDown(sl.reset);

  Future<void> pump(
    WidgetTester tester,
    VolumeState state, {
    EntitlementState entitlement = const EntitlementActive(
      Entitlement(isActive: true),
    ),
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 12000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    when(() => volume.state).thenReturn(state);
    final settings = _SettingsCubit();
    when(() => settings.state)
        .thenReturn(SettingsState(UserSettings.defaultsFor(null)));
    final catalogue = _CatalogueCubit();
    when(() => catalogue.state).thenReturn(const CatalogueReady([]));
    final model = _ModelCubit();
    when(() => model.state).thenReturn(const BodyModelFailed());
    when(model.load).thenAnswer((_) async {});
    final premium = _EntitlementCubit();
    when(() => premium.state).thenReturn(entitlement);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const VolumePage()),
        GoRoute(path: Routes.paywall, builder: (_, _) => const Text('Paywall')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          RepositoryProvider.value(value: fakeAnalytics(telemetry)),
          BlocProvider<EntitlementCubit>.value(value: premium),
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<ExerciseCatalogueCubit>.value(value: catalogue),
          BlocProvider<BodyModelCubit>.value(value: model),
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

  VolumeState ready(List<WeekVolume> weeks, {CalendarDate? week}) =>
      VolumeState(
        week: week ?? monday,
        thisWeek: monday,
        status: VolumeStatus.ready,
        weeks: weeks,
      );

  testWidgets('the week, every muscle with the trained ones first, and the '
      'trend loading', (tester) async {
    await pump(tester, ready([weekOf(monday, 14)]));

    expect(find.text('Nov 9–15'), findsOneWidget);
    expect(find.text('Sets per muscle'), findsOneWidget);
    expect(find.text('14 total'), findsOneWidget);
    final bands = tester.widgetList<VolumeBand>(find.byType(VolumeBand));
    expect(bands.length, Muscle.values.length);
    expect(bands.first.muscle, Muscle.pec);
    expect(bands.last.sets.total, 0);
    final bars = tester.widgetList<BandBar>(find.byType(BandBar)).toList();
    expect(bars.first.muted, isFalse);
    expect(bars.last.muted, isTrue);
    expect(
      find.text(
        'target 10–20 per muscle · tap a muscle on the model or a bar to '
        'see its exercises',
      ),
      findsOneWidget,
    );
    expect(find.text('12-week trend'), findsOneWidget);
  });

  testWidgets('the trend charts each week\'s total, without Premium', (
    tester,
  ) async {
    final weeks = [
      for (var i = trendWeeks - 1; i >= 0; i--)
        weekOf(monday.addDays(-7 * i), i == 0 ? 14 : 10),
    ];
    await pump(tester, ready(weeks));

    final chart = tester.widget<Chart>(
      find.ancestor(
        of: find.text('12-week trend'),
        matching: find.byType(Chart),
      ),
    );
    expect(chart.values, [for (final week in weeks) week.totalSets.toDouble()]);
    expect(chart.detail, '14 sets');
    expect(chart.startLabel, 'Aug 24');
    expect(chart.endLabel, 'Nov 9');
    expect(chart.pointLabel!(trendWeeks - 1), '14 sets · Nov 9–15');
  });

  testWidgets('a past week without sets says so, with the trend under it', (
    tester,
  ) async {
    await pump(tester, ready([weekOf(before, 0)], week: before));

    expect(find.text('Nov 2–8'), findsOneWidget);
    expect(find.text('No sets that week'), findsOneWidget);
    expect(
      find.text('Weekly sets per muscle fill in as you train.'),
      findsOneWidget,
    );
    expect(find.byType(VolumeBand), findsNothing);
    expect(find.text('12-week trend'), findsOneWidget);
  });

  testWidgets('this week without sets', (tester) async {
    await pump(tester, ready([weekOf(monday, 0)]));
    expect(find.text('No sets this week'), findsOneWidget);
  });

  testWidgets('a muscle opens its sheet; one without sets says so', (
    tester,
  ) async {
    await pump(tester, ready(trendTo(monday, 14)));

    await tester.tap(find.text('Chest'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgeBottomSheet), findsOneWidget);
    expect(find.text('14 sets · 10–20 sets'), findsOneWidget);
    expect(find.text('Push · Nov 13'), findsOneWidget);
    expect(find.text('Last 12 weeks'), findsOneWidget);
    Navigator.of(tester.element(find.byType(ForgeBottomSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calves'));
    await tester.pumpAndSettle();
    expect(find.text('0 sets · Under 10 sets'), findsOneWidget);
    expect(find.text('No sets for this muscle this week.'), findsOneWidget);
  });

  testWidgets('the sheet charts the muscle\'s weeks over the band', (
    tester,
  ) async {
    final weeks = [
      for (var i = trendWeeks - 1; i >= 0; i--)
        weekOf(monday.addDays(-7 * i), 12),
    ];
    await pump(tester, ready(weeks));

    await tester.tap(find.text('Chest'));
    await tester.pumpAndSettle();
    final chart = tester.widget<Chart>(
      find.descendant(
        of: find.byType(ForgeBottomSheet),
        matching: find.byType(Chart),
      ),
    );
    expect(chart.title, 'Last 12 weeks');
    expect(chart.card, isFalse);
    expect(chart.band, (low: 10.0, high: 20.0));
    expect(chart.bars!.length, trendWeeks);
    expect(chart.bars!.last.label, '9');
    expect(chart.bars!.last.value, 12);
    expect(chart.bars!.last.tooltip, startsWith('12 sets · week of '));
  });

  testWidgets('a past week\'s sheet trend ends with that week', (tester) async {
    await pump(tester, ready(trendTo(before, 12), week: before));

    await tester.tap(find.text('Chest'));
    await tester.pumpAndSettle();
    expect(find.text('12 weeks to Nov 8'), findsOneWidget);
  });

  testWidgets('loading keeps the week and the card title', (tester) async {
    await pump(tester, VolumeState(week: monday, thisWeek: monday));

    expect(find.text('Nov 9–15'), findsOneWidget);
    expect(find.text('Sets per muscle'), findsOneWidget);
    expect(find.byType(VolumeBand), findsNothing);
  });

  testWidgets('a failure keeps the week over the error', (tester) async {
    when(volume.retry).thenReturn(null);
    await pump(
      tester,
      VolumeState(week: monday, thisWeek: monday, status: VolumeStatus.failure),
    );

    expect(find.text('Couldn\'t load your workouts'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(volume.retry).called(1);
  });

  group('for a free user', () {
    const free = EntitlementInactive();

    /// [muscles] muscles, each with fewer sets than the one before.
    WeekVolume trainedWeek(int muscles) => WeekVolume(monday, [
      for (var i = 0; i < muscles; i++)
        VolumeEntry(
          workoutId: 'w$i',
          workoutName: 'Push',
          startedAt: DateTime(2026, 11, 13, 18),
          exerciseId: 'e$i',
          exerciseName: 'Exercise $i',
          sets: 20 - i,
          muscles: (main: [Muscle.values[i]], secondary: const []),
        ),
    ]);

    List<VolumeBand> openBands(WidgetTester tester) => [
      for (final band in tester.widgetList<VolumeBand>(find.byType(VolumeBand)))
        if (find
            .ancestor(of: find.byWidget(band), matching: lockedContent)
            .evaluate()
            .isEmpty)
          band,
    ];

    testWidgets('the locks follow counted sets, not main sets', (tester) async {
      VolumeEntry entry(int i, int sets, List<Muscle> main, List<Muscle> sec) =>
          VolumeEntry(
            workoutId: 'w$i',
            workoutName: 'Push',
            startedAt: DateTime(2026, 11, 13, 18),
            exerciseId: 'e$i',
            exerciseName: 'Exercise $i',
            sets: sets,
            muscles: (main: main, secondary: sec),
          );
      final m = Muscle.values;
      // Main sets: 10, 9, 8 and 7; the fourth also gets 28 assisting sets,
      // 14 counted, which puts it first (21 counted in all).
      final week = WeekVolume(monday, [
        entry(0, 10, [m[0]], const []),
        entry(1, 9, [m[1]], const []),
        entry(2, 8, [m[2]], const []),
        entry(3, 7, [m[3]], const []),
        entry(4, 28, const [], [m[3]]),
      ]);
      await pump(tester, ready([week]), entitlement: free);

      expect(openBands(tester).map((band) => band.muscle), [m[3], m[0], m[1]]);
      expect(find.byType(SetsKey), findsOneWidget);
    });

    testWidgets('no key without assisting sets', (tester) async {
      await pump(tester, ready([trainedWeek(2)]), entitlement: free);
      expect(find.byType(SetsKey), findsNothing);
    });

    testWidgets('the three most trained muscles stay open, the rest locked', (
      tester,
    ) async {
      final week = trainedWeek(5);
      await pump(tester, ready([week]), entitlement: free);

      expect(openBands(tester).map((band) => band.muscle), [
        for (final muscle in week.musclesBySets.take(3)) muscle,
      ]);
      expect(find.text('Every muscle\'s sets'), findsOneWidget);
      expect(find.text('See all your muscles with Premium.'), findsOneWidget);
      expect(find.text('Sets per muscle'), findsOneWidget);
      expect(find.text('Chest'), findsWidgets);
    });

    testWidgets('fewer than four trained muscles lock nothing', (tester) async {
      await pump(tester, ready([trainedWeek(3)]), entitlement: free);

      expect(find.text('Every muscle\'s sets'), findsNothing);
      expect(openBands(tester).length, Muscle.values.length);
    });

    testWidgets('the lock opens the paywall and logs the feature', (
      tester,
    ) async {
      await pump(tester, ready([trainedWeek(5)]), entitlement: free);

      await tester.tap(find.text('Get Premium').first);
      await tester.pumpAndSettle();

      expect(find.text('Paywall'), findsOneWidget);
      expect(telemetry.logged, [
        [
          'premium_lock_tap',
          {'feature': 'muscle_volume'},
        ],
      ]);
    });

    testWidgets('the 12-week trend is locked, and logs its own feature', (
      tester,
    ) async {
      await pump(tester, ready(trendTo(monday, 14)), entitlement: free);

      expect(find.text('Your 12-week trend'), findsOneWidget);
      // The title stays sharp; only the plot sits under the blur.
      final blurred = find.descendant(
        of: find.byType(ImageFiltered),
        matching: find.text('12-week trend'),
      );
      expect(blurred, findsNothing);
      expect(find.text('12-week trend'), findsOneWidget);
      await tester.tap(find.text('Get Premium'));
      await tester.pumpAndSettle();

      expect(telemetry.logged, [
        [
          'premium_lock_tap',
          {'feature': 'volume_trend'},
        ],
      ]);
    });

    /// Five muscles trained in the shown week, each with fewer sets than the
    /// one before, after weeks without sets.
    List<WeekVolume> fiveTrained() => [
      ...trendTo(monday, 0).take(trendWeeks - 1),
      trainedWeek(5),
    ];

    testWidgets(
      'a locked muscle\'s sheet keeps its sets and exercises locked',
      (tester) async {
        final week = trainedWeek(5);
        await pump(tester, ready(fiveTrained()), entitlement: free);
        final muscle = week.musclesBySets[4];

        tester.widget<VolumeModel>(find.byType(VolumeModel)).onOpen!(muscle);
        await tester.pumpAndSettle();

        final sheet = find.byType(ForgeBottomSheet);
        expect(sheet, findsOneWidget);
        expect(tester.widget<ForgeBottomSheet>(sheet).subtitle, isNull);
        for (final text in [
          '16 sets · 10–20 sets',
          'Exercise 4',
          'Contributing exercises',
        ]) {
          final shown = find.descendant(of: sheet, matching: find.text(text));
          if (shown.evaluate().isEmpty) continue;
          expect(
            find.ancestor(of: shown.first, matching: lockedContent),
            findsOneWidget,
            reason: text,
          );
        }
        expect(
          find.descendant(
            of: sheet,
            matching: find.text('16 sets · 10–20 sets'),
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.descendant(of: sheet, matching: find.text('Get Premium')).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Paywall'), findsOneWidget);
        expect(telemetry.logged, [
          [
            'premium_lock_tap',
            {'feature': 'muscle_volume'},
          ],
        ]);
      },
    );

    testWidgets('an open muscle\'s sheet is not locked', (tester) async {
      final week = trainedWeek(5);
      await pump(tester, ready(fiveTrained()), entitlement: free);

      tester.widget<VolumeModel>(find.byType(VolumeModel)).onOpen!(
        week.musclesBySets.first,
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<ForgeBottomSheet>(find.byType(ForgeBottomSheet)).subtitle,
        '20 sets · 10–20 sets',
      );
      expect(
        find.descendant(
          of: find.byType(ForgeBottomSheet),
          matching: lockedContent,
        ),
        findsOneWidget, // only its history
      );
    });

    testWidgets('a muscle still opens its sheet, with its history locked', (
      tester,
    ) async {
      await pump(tester, ready(trendTo(monday, 14)), entitlement: free);

      await tester.tap(find.text('Chest'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgeBottomSheet), findsOneWidget);
      expect(find.text('Push · Nov 13'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ForgeBottomSheet),
          matching: find.text('Your 12-week trend'),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('an unknown status locks nothing', (tester) async {
    await pump(
      tester,
      ready(trendTo(monday, 14)),
      entitlement: const EntitlementUnknown(),
    );

    expect(lockedContent, findsNothing);
  });

  testWidgets('Premium locks nothing', (tester) async {
    await pump(tester, ready(trendTo(monday, 14)));

    expect(lockedContent, findsNothing);
  });
}
