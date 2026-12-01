import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/plate_calculator.dart';
import 'package:get_workout/features/calculators/domain/calculation.dart';
import 'package:get_workout/features/calculators/domain/calculators_usecases.dart';
import 'package:get_workout/features/calculators/domain/plates.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/domain/effort.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/set_bar.dart';
import 'package:get_workout/features/workout/presentation/workout_editor.dart';
import 'package:get_workout/features/workout/presentation/widgets/plates_strip.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../fake_analytics.dart';
import '../../exercises/fixtures.dart' as catalogue;
import '../fixtures.dart';

class _MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class _MockEntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

class _MockCatalogueCubit extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

class _MockEditor extends Mock implements WorkoutEditor<EditedWorkout> {}

Calculation<PlateLoad> _loadPlates(
  double targetKg, {
  required double barKg,
  required List<Plate> plates,
}) => const LoadPlates()(targetKg: targetKg, barKg: barKg, plates: plates);

void main() {
  setUpAll(() {
    registerFallbackValue((exercise: 0, set: 0));
    registerFallbackValue(UserSettings.defaultsFor(null));
  });

  late _MockEditor editor;
  late _MockSettingsCubit settings;

  Future<void> pump(
    WidgetTester tester, {
    required WorkoutSet set,
    List<WorkoutSet> before = const [],
    LoggingType type = LoggingType.weightReps,
    WeightUnit unit = WeightUnit.kg,
    bool plates = true,
    List<Equipment> equipment = const [Equipment.barbell],
    bool known = true,
    bool refused = false,
    bool platesOn = true,
    bool collapsed = false,
    EntitlementState entitlement = const EntitlementActive(
      Entitlement(isActive: true),
    ),
  }) {
    editor = _MockEditor();
    when(() => editor.toggledSet(any())).thenReturn(null);
    settings = _MockSettingsCubit();
    when(() => settings.state).thenReturn(
      SettingsState(
        UserSettings(
          weightUnit: unit,
          lengthUnit: LengthUnit.cm,
          platesInWorkout: platesOn,
          platesCollapsed: collapsed,
        ),
        loaded: true,
      ),
    );
    when(() => settings.update(any())).thenAnswer((_) async {});
    final premium = _MockEntitlementCubit();
    when(() => premium.state).thenReturn(entitlement);
    final exercises = _MockCatalogueCubit();
    when(() => exercises.state).thenReturn(
      CatalogueReady([
        if (known) catalogue.exercise('Bench Press', equipment: equipment),
      ]),
    );
    final router = GoRouter(
      routes: [
        GoRoute(path: Routes.paywall, builder: (_, _) => const Text('Paywall')),
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: MultiBlocProvider(
              providers: [
                RepositoryProvider.value(value: fakeAnalytics()),
                BlocProvider<EntitlementCubit>.value(value: premium),
                BlocProvider<SettingsCubit>.value(value: settings),
                BlocProvider<ExerciseCatalogueCubit>.value(value: exercises),
              ],
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SetBar(
                  state: ActiveWorkoutState(
                    status: WorkoutStatus.active,
                    workout: workout('w', [
                      exercise('Bench Press', [...before, set], type: type),
                    ]),
                    picked: (exercise: 0, set: before.length),
                    invalidSet: refused
                        ? (exercise: 0, set: before.length)
                        : null,
                  ),
                  editor: editor,
                  loadPlates: plates ? _loadPlates : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    return tester.pumpWidget(
      MaterialApp.router(
        theme: AppPreset.shipped.lightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  Finder strip() => find.byType(PlatesStrip);

  String texts() => [
    for (final text
        in find.descendant(of: strip(), matching: find.byType(Text)).evaluate())
      (text.widget as Text).data,
  ].join('|');

  testWidgets('the strip shows the load of one side and the plates', (
    tester,
  ) async {
    await pump(tester, set: lift(82.5, 8, done: false));

    expect(texts(), '31.25 kg / side|25 + 5 + 1.25 · 20 kg bar');
    expect(find.byType(PlateBar), findsOneWidget);
  });

  testWidgets('a weight the plates cannot make says the closest load', (
    tester,
  ) async {
    await pump(tester, set: lift(63.7, 8, done: false));

    expect(texts(), '21.25 kg / side|20 + 1.25 · 20 kg bar · closest 62.5 kg');
  });

  testWidgets('the bar alone takes no plates', (tester) async {
    await pump(tester, set: lift(20, 8, done: false));

    expect(texts(), 'No plates|20 kg bar');
  });

  testWidgets('a weight below the bar says so', (tester) async {
    await pump(tester, set: lift(15, 8, done: false));

    expect(texts(), 'Lighter than the 20 kg bar.');
  });

  testWidgets('pound plates are listed in pounds', (tester) async {
    await pump(
      tester,
      set: lift(WeightUnit.lb.toKg(225), 5, done: false),
      unit: WeightUnit.lb,
    );

    expect(texts(), '90 lb / side|45 + 45 · 45 lb bar');
  });

  testWidgets('a tap on the strip opens the full plate view', (tester) async {
    await pump(tester, set: lift(82.5, 8, done: false));

    await tester.tap(find.text('31.25 kg / side'));
    await tester.pumpAndSettle();

    final card = tester.widget<PlateCalculator>(find.byType(PlateCalculator));
    expect(card.target, '82.5 kg');
    expect(card.perSide, '31.25 kg');
    expect(card.plates.map((plate) => plate.short), ['25', '5', '1.25']);
  });

  testWidgets('the arrow folds the strip and the row opens it again', (
    tester,
  ) async {
    await pump(tester, set: lift(82.5, 8, done: false));
    await tester.tap(find.bySemanticsLabel('Hide plates'));
    final folded =
        verify(() => settings.update(captureAny())).captured.single
            as UserSettings;
    expect(folded.platesCollapsed, isTrue);

    await pump(tester, set: lift(82.5, 8, done: false), collapsed: true);
    expect(texts(), 'Plates');
    await tester.tap(strip());
    final shown =
        verify(() => settings.update(captureAny())).captured.single
            as UserSettings;
    expect(shown.platesCollapsed, isFalse);
  });

  testWidgets('a free user has a row with the Premium tag, which opens the '
      'paywall', (tester) async {
    await pump(
      tester,
      set: lift(82.5, 8, done: false),
      entitlement: const EntitlementInactive(),
    );

    expect(texts(), 'Plates per side|Premium');
    expect(find.byType(PlateBar), findsNothing);
    await tester.tap(find.text('Plates per side'));
    await tester.pumpAndSettle();
    expect(find.text('Paywall'), findsOneWidget);

    await pump(
      tester,
      set: lift(82.5, 8, done: false),
      entitlement: const EntitlementInactive(),
      collapsed: true,
    );
    expect(texts(), 'Plates');
  });

  testWidgets('while Premium is unknown neither shows', (tester) async {
    await pump(
      tester,
      set: lift(82.5, 8, done: false),
      entitlement: const EntitlementUnknown(),
    );
    expect(strip(), findsNothing);
  });

  testWidgets('the setting off hides it for everyone', (tester) async {
    await pump(tester, set: lift(82.5, 8, done: false), platesOn: false);
    expect(strip(), findsNothing);

    await pump(
      tester,
      set: lift(82.5, 8, done: false),
      platesOn: false,
      entitlement: const EntitlementInactive(),
    );
    expect(strip(), findsNothing);
  });

  testWidgets('no strip without a weight on a bar to break down', (
    tester,
  ) async {
    await pump(tester, set: lift(82.5, 8, done: false), plates: false);
    expect(strip(), findsNothing);

    await pump(
      tester,
      set: lift(10, 6, done: false),
      type: LoggingType.weightedBodyweight,
    );
    expect(strip(), findsNothing);

    await pump(tester, set: const WorkoutSet(type: SetType.normal, reps: 8));
    expect(strip(), findsNothing);

    await pump(
      tester,
      set: lift(32, 40, done: false),
      type: LoggingType.weightDuration,
    );
    expect(strip(), findsOneWidget);
  });

  testWidgets('only an exercise on a plate-loaded bar has the strip', (
    tester,
  ) async {
    for (final equipment in const [
      [Equipment.dumbbell, Equipment.bench],
      [Equipment.smithMachine],
    ]) {
      await pump(tester, set: lift(32, 8, done: false), equipment: equipment);
      expect(strip(), findsNothing);
    }
  });

  for (final (equipment, weight, bar) in const [
    ([Equipment.ezBar], 30.0, '10 kg'),
    ([Equipment.trapBar], 85.0, '25 kg'),
    ([Equipment.ezBar, Equipment.barbell], 60.0, '20 kg'),
  ]) {
    testWidgets('$equipment loads a $bar bar', (tester) async {
      await pump(
        tester,
        set: lift(weight, 5, done: false),
        equipment: equipment,
      );
      expect(texts(), contains('$bar bar'));
    });
  }

  testWidgets('an exercise the catalogue does not know has no strip', (
    tester,
  ) async {
    await pump(tester, set: lift(82.5, 8, done: false), known: false);
    expect(strip(), findsNothing);
  });

  testWidgets('a refused tick rings the empty field and says why once', (
    tester,
  ) async {
    await pump(
      tester,
      set: const WorkoutSet(type: SetType.normal, reps: 8),
      refused: true,
    );

    expect(
      find.widgetWithText(StepperFieldError, "Enter the set's values first."),
      findsOneWidget,
    );
    final fields = tester.widgetList<StepperField>(find.byType(StepperField));
    expect(fields.map((field) => field.invalid), [true, false]);
  });

  group('a weight more than double the set before', () {
    Future<void> logHeavy(WidgetTester tester) async {
      await pump(
        tester,
        before: [lift(40, 10)],
        set: lift(403, 10, done: false),
      );
      await tester.tap(find.text('Log set'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks before it is logged', (tester) async {
      await logHeavy(tester);

      expect(find.text('Log 403 kg?'), findsOneWidget);
      expect(
        find.text("That's far more than your last set (40 kg)."),
        findsOneWidget,
      );
      verifyNever(() => editor.toggleDone(any()));
    });

    testWidgets('is logged once confirmed', (tester) async {
      await logHeavy(tester);
      await tester.tap(find.text('Log 403 kg'));
      await tester.pumpAndSettle();

      verify(() => editor.toggleDone((exercise: 0, set: 1))).called(1);
    });

    testWidgets('is left unlogged to fix', (tester) async {
      await logHeavy(tester);
      await tester.tap(find.text('Fix the weight'));
      await tester.pumpAndSettle();

      expect(find.text('Log 403 kg?'), findsNothing);
      verifyNever(() => editor.toggleDone(any()));
    });

    testWidgets('a plausible weight is logged without asking', (tester) async {
      await pump(
        tester,
        before: [lift(40, 10)],
        set: lift(80, 10, done: false),
      );
      await tester.tap(find.text('Log set'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgeDialog), findsNothing);
      verify(() => editor.toggleDone((exercise: 0, set: 1))).called(1);
    });

    testWidgets('pounds are shown in pounds', (tester) async {
      await pump(
        tester,
        unit: WeightUnit.lb,
        before: [lift(WeightUnit.lb.toKg(100), 10)],
        set: lift(WeightUnit.lb.toKg(250), 10, done: false),
      );
      await tester.tap(find.text('Log set'));
      await tester.pumpAndSettle();

      expect(find.text('Log 250 lb?'), findsOneWidget);
      expect(
        find.text("That's far more than your last set (100 lb)."),
        findsOneWidget,
      );
    });
  });

  testWidgets("a done set's effort: rows with their meaning, no Skip", (
    tester,
  ) async {
    const set = WorkoutSet(
      type: SetType.normal,
      weightKg: 82.5,
      reps: 8,
      done: true,
      rir: 1,
    );
    await pump(tester, set: set);

    final grid = tester.widget<ChoiceGrid>(find.byType(ChoiceGrid));
    // The same rows as the effort question.
    expect(grid.form, ChoiceListForm.inline);
    expect(grid.options.map((option) => option.label), [
      'Easy',
      'Moderate',
      'Hard',
      'Max',
      'Failed',
    ]);
    expect(grid.options.first.hint, '4+ reps left');
    expect(grid.options.last.hint, 'last rep missed');
    expect(grid.selected, 2);
    expect(find.text('Skip'), findsNothing);
    final settings = BlocProvider.of<SettingsCubit>(
      tester.element(find.byType(SetBar)),
    );
    when(() => settings.tipSeen(Tip.effort)).thenAnswer((_) async {});
    await tester.tap(find.text('Max'));
    verify(
      () =>
          editor.setEffort((exercise: 0, set: 0), const EffortStep.reserve(0)),
    ).called(1);
    // The chosen step again clears it.
    await tester.tap(find.text('Hard'));
    verify(() => editor.setEffort((exercise: 0, set: 0), null)).called(1);
  });

  group('SetBarLayout', () {
    const panel = Key('panel');

    Future<double> panelHeight(WidgetTester tester, bool fullHeight) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppPreset.slate.lightTheme(),
          // The test screen is 600 tall.
          home: SetBarLayout(
            fullHeight: fullHeight,
            content: const SizedBox.expand(),
            panel: const SingleChildScrollView(
              child: SizedBox(key: panel, height: 500),
            ),
          ),
        ),
      );
      return tester
          .getSize(
            find.ancestor(
              of: find.byKey(panel),
              matching: find.byType(SingleChildScrollView),
            ),
          )
          .height;
    }

    testWidgets('the panel takes at most its share of the page', (
      tester,
    ) async {
      expect(
        await panelHeight(tester, false),
        600 * SetBarLayout.maxBottomShare,
      );
    });

    testWidgets('a full-height panel takes its own height', (tester) async {
      expect(await panelHeight(tester, true), 500);
    });
  });
}
