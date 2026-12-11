import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_catalogue_cubit.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';
import 'package:get_workout/features/programs/domain/catalogue_program.dart';
import 'package:get_workout/features/programs/domain/catalogue_queries.dart';
import 'package:get_workout/features/programs/presentation/catalogue_detail_cubit.dart';
import 'package:get_workout/features/programs/presentation/premium_prompt.dart';
import 'package:get_workout/features/programs/presentation/program_catalogue_cubit.dart';
import 'package:get_workout/features/programs/presentation/program_suggestion_page.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';
import 'fixtures.dart';

class _CatalogueCubit extends MockCubit<ProgramCatalogueState>
    implements ProgramCatalogueCubit {}

class _DetailCubit extends MockCubit<CatalogueDetailState>
    implements CatalogueDetailCubit {}

class _ExerciseCatalogue extends MockCubit<ExerciseCatalogueState>
    implements ExerciseCatalogueCubit {}

const _continue = 'Start this plan';

void main() {
  // The best match for the profile below, and premium.
  final paid = card(
    'paid',
    premium: true,
    goal: Goal.getStronger,
    level: Level.intermediate,
    daysPerWeek: 4,
    profile: EquipmentProfile.fullGym,
  );
  // One level below and a related goal: matches only the days and the
  // equipment.
  final free = card(
    'free',
    daysPerWeek: 4,
    profile: EquipmentProfile.fullGym,
    order: 2,
  );
  final profile = TrainingProfile(
    goal: Goal.getStronger,
    level: Level.intermediate,
    daysPerWeek: 4,
    equipment: EquipmentProfile.fullGym.equipment,
  );

  late _CatalogueCubit catalogue;
  late _DetailCubit detail;
  late StreamController<CatalogueDetailState> details;
  late List<bool> paywallAnswers;
  late int paywalls;
  late int onboardingPaywalls;
  late int interludes;
  late _ExerciseCatalogue exercises;

  setUpAll(() => registerFallbackValue(CopyIntent.keep));

  setUp(() {
    paywalls = 0;
    onboardingPaywalls = 0;
    interludes = 0;
    exercises = _ExerciseCatalogue();
    when(() => exercises.state).thenReturn(const CatalogueLoading());
    paywallAnswers = [];
    catalogue = _CatalogueCubit();
    detail = _DetailCubit();
    details = StreamController.broadcast();
    when(() => detail.existingCopyId).thenReturn(null);
    when(() => detail.requireProgramSlot(any())).thenAnswer((_) async => true);
    when(() => detail.copyOnceReady(any())).thenReturn(null);
    when(detail.copyHandled).thenReturn(null);
    sl
      ..registerSingleton<ProgramCatalogueCubit>(catalogue)
      ..registerFactoryParam<CatalogueDetailCubit, String, String>(
        (_, _) => detail,
      )
      ..registerSingleton(OnboardingObstacle())
      ..registerSingleton(
        PremiumPrompt((_) async {
          paywalls++;
          return paywallAnswers.removeAt(0);
        }),
      );
  });

  tearDown(() async {
    await details.close();
    await sl.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    required List<CatalogueProgram> programs,
    required CatalogueDetailState detailState,
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 3000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    when(() => catalogue.state).thenReturn(
      ProgramCatalogueState(
        status: ProgramCatalogueStatus.ready,
        programs: programs,
        profile: profile,
        premium: false,
      ),
    );
    whenListen(detail, details.stream, initialState: detailState);
    Widget location(BuildContext _, GoRouterState state) =>
        Text('at ${state.uri}');
    final router = GoRouter(
      initialLocation: '/suggestion',
      routes: [
        GoRoute(
          path: '/suggestion',
          builder: (_, _) => ProgramSuggestionPage(
            beforeLeaving: (_) async => onboardingPaywalls++,
            interlude: (_, done) => Scaffold(
              body: TextButton(
                onPressed: () {
                  interludes++;
                  done();
                },
                child: const Text('Interlude done'),
              ),
            ),
          ),
        ),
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
      RepositoryProvider<Analytics>.value(
        value: fakeAnalytics(),
        child: BlocProvider<ExerciseCatalogueCubit>.value(
          value: exercises,
          child: MaterialApp.router(
            theme: AppPreset.slate.lightTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    // "Plan being prepared" runs its course.
    await tester.pumpAndSettle();
  }

  /// Taps Continue, then ends the interlude if it shows. Pumps rather
  /// than settles: Continue spins while the program is being saved.
  Future<void> continueWithPlan(WidgetTester tester) async {
    Future<void> frames() async {
      for (var i = 0; i < 3; i++) {
        await tester.pump();
      }
    }

    await tester.tap(find.text(_continue));
    await frames();
    if (find.text('Interlude done').evaluate().isNotEmpty) {
      await tester.tap(find.text('Interlude done'));
      await frames();
    }
  }

  CatalogueDetailState locked() =>
      CatalogueDetailState(status: CatalogueDetailStatus.locked, program: paid);

  CatalogueDetailState ready(CatalogueProgram program) => CatalogueDetailState(
    status: CatalogueDetailStatus.ready,
    program: program,
    useStatus: UseStatus.ready,
  );

  testWidgets('the best match is suggested even when premium, tagged so', (
    tester,
  ) async {
    await pump(tester, programs: [free, paid], detailState: locked());

    expect(find.text('Built from your answers'), findsOneWidget);
    expect(find.text('Program paid'), findsOneWidget);
    expect(find.text('Program free'), findsNothing);
    // The answers, then the tag; the equipment is a fit row's answer too.
    for (final chip in ['Get stronger', '4 days', 'Intermediate', 'Premium']) {
      expect(find.text(chip), findsOneWidget);
    }
    expect(find.text('Full gym'), findsNWidgets(2));
    expect(find.text('Why this plan fits you'), findsOneWidget);
    expect(find.text('The big lifts come first, heavy'), findsOneWidget);
    expect(find.text('4 days a week · Intermediate'), findsOneWidget);
    expect(find.text('4 workouts a week, each muscle twice'), findsOneWidget);
    expect(find.text('Only exercises your equipment allows'), findsOneWidget);
  });

  testWidgets('a free suggestion has no tag, and why names only what matches', (
    tester,
  ) async {
    await pump(tester, programs: [free], detailState: ready(free));

    expect(find.text('Premium'), findsNothing);
    // Only the days and the equipment match: the level stays out of the
    // days' line.
    expect(find.text('The big lifts come first, heavy'), findsNothing);
    expect(find.text('4 days a week · Intermediate'), findsNothing);
    expect(find.text('4 workouts a week, each muscle twice'), findsOneWidget);
    expect(find.text('Only exercises your equipment allows'), findsOneWidget);

    await continueWithPlan(tester);
    expect(interludes, 1);
    expect(onboardingPaywalls, 1);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
    expect(paywalls, 0);
  });

  testWidgets('See other programs goes through the interlude and the '
      'onboarding paywall to the catalogue', (tester) async {
    await pump(tester, programs: [free], detailState: ready(free));

    await tester.tap(find.text('See other programs'));
    await tester.pumpAndSettle();
    expect(find.text('Interlude done'), findsOneWidget);
    expect(onboardingPaywalls, 0);

    await tester.tap(find.text('Interlude done'));
    await tester.pumpAndSettle();
    expect(onboardingPaywalls, 1);
    expect(find.text('at /programs/catalogue'), findsOneWidget);
    verifyNever(() => detail.copyOnceReady(any()));
  });

  /// The user is at the free limit: the paywall opens when asked.
  void atLimit() => when(() => detail.requireProgramSlot(any())).thenAnswer(
    (call) => (call.positionalArguments.first as Future<bool> Function())(),
  );

  testWidgets('at the program limit Start opens the paywall and saves '
      'nothing unless Premium was bought', (tester) async {
    atLimit();
    paywallAnswers = [false];
    await pump(tester, programs: [free], detailState: ready(free));

    await continueWithPlan(tester);

    expect(paywalls, 1);
    verifyNever(() => detail.copyOnceReady(any()));
    expect(find.text(_continue), findsOneWidget);

    // Back on the plan, Continue leaves without the interlude.
    paywallAnswers = [true];
    await continueWithPlan(tester);
    expect(interludes, 1);
    expect(paywalls, 2);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
  });

  testWidgets('Premium bought on the locked program\'s paywall skips the '
      'limit check', (tester) async {
    atLimit();
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());

    await continueWithPlan(tester);

    expect(paywalls, 1);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
  });

  testWidgets('Start on a premium program opens the paywall; closed, the '
      'suggestion is passed without the onboarding paywall', (tester) async {
    paywallAnswers = [false];
    await pump(tester, programs: [paid], detailState: locked());

    await continueWithPlan(tester);
    await tester.pumpAndSettle();

    expect(paywalls, 1);
    expect(find.text('at /today'), findsOneWidget);
    expect(onboardingPaywalls, 0);
    verifyNever(() => detail.copyOnceReady(any()));
  });

  ForgeButton startButton(WidgetTester tester) =>
      tester.widget<ForgeButton>(find.widgetWithText(ForgeButton, _continue));

  testWidgets('subscribed on that paywall, the program is saved once it '
      'unlocks and opens', (tester) async {
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());

    await continueWithPlan(tester);
    await tester.pump();
    expect(paywalls, 1);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);

    // Continue spins while the copy waits for the program to unlock.
    details.add(locked().copyWith(queuedCopy: () => CopyIntent.keep));
    await tester.pump();
    await tester.pump();
    expect(startButton(tester).loading, isTrue);
    expect(startButton(tester).onPressed, isNull);

    details.add(
      ready(paid).copyWith(
        copyStatus: CopyStatus.copied,
        copyIntent: () => CopyIntent.keep,
        copyId: () => 'c1',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('at /programs/c1?created=true&from=onboarding'), findsOne);
    // Just subscribed: no onboarding paywall.
    expect(onboardingPaywalls, 0);
  });

  testWidgets('a copy saved and started lands on Today', (tester) async {
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());
    await continueWithPlan(tester);

    details.add(
      ready(paid).copyWith(
        copyStatus: CopyStatus.copied,
        copyIntent: () => CopyIntent.start,
        copyId: () => 'c1',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('at /today'), findsOneWidget);
    verify(detail.copyHandled).called(1);
  });

  testWidgets('subscribed, but the server never unlocks the program: '
      'Start stops spinning, says so and tries again', (tester) async {
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());
    await continueWithPlan(tester);
    await tester.pump();
    details.add(
      CatalogueDetailState(
        status: CatalogueDetailStatus.unlocking,
        program: paid,
        queuedCopy: CopyIntent.keep,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(startButton(tester).loading, isTrue);

    details.add(
      CatalogueDetailState(
        status: CatalogueDetailStatus.unlocking,
        program: paid,
        copyStatus: CopyStatus.failed,
        copyIntent: CopyIntent.keep,
        copyFailure: const PermissionFailure(),
      ),
    );
    await tester.pump();
    verify(detail.copyHandled).called(1);
    details.add(
      CatalogueDetailState(
        status: CatalogueDetailStatus.unlocking,
        program: paid,
      ),
    );
    await tester.pump();
    expect(
      find.text(
        "Premium is active, but this program isn't unlocked yet. "
        'Try again in a moment.',
      ),
      findsOneWidget,
    );
    expect(startButton(tester).loading, isFalse);
    expect(find.text('at /suggestion'), findsNothing);

    await tester.tap(find.text(_continue));
    await tester.pump();
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(2);
    expect(paywalls, 1);
  });

  testWidgets('nothing to suggest goes through the interlude and the '
      'onboarding paywall to Today', (tester) async {
    await pump(
      tester,
      programs: [card('home', profile: EquipmentProfile.homeGym)],
      detailState: locked(),
    );

    expect(find.text(_continue), findsNothing);
    await tester.tap(find.text('Interlude done'));
    await tester.pumpAndSettle();
    expect(find.text('at /today'), findsOneWidget);
    expect(onboardingPaywalls, 1);
  });
}
