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

  setUpAll(() => registerFallbackValue(CopyIntent.keep));

  setUp(() {
    paywalls = 0;
    onboardingPaywalls = 0;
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
        child: MaterialApp.router(
          theme: AppPreset.slate.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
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

    expect(find.text('Program paid'), findsOneWidget);
    expect(find.text('Program free'), findsNothing);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.text('Recommended for you · free'), findsNothing);
    final tag = find.widgetWithText(ForgeTag, 'Premium');
    expect(tester.widget<ForgeTag>(tag).kind, ForgeTagKind.premium);
    expect(
      find.text(
        'You want to get stronger, train 4 days and use a full gym. '
        'For paid.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a free suggestion says so, and why names only what matches', (
    tester,
  ) async {
    await pump(tester, programs: [free], detailState: ready(free));

    expect(find.text('Recommended for you · free'), findsOneWidget);
    expect(find.widgetWithText(ForgeTag, 'Premium'), findsNothing);
    expect(
      find.text('You want to train 4 days and use a full gym. For free.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Start this program'));
    await tester.pump();
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
    expect(paywalls, 0);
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

    await tester.tap(find.text('Start this program'));
    await tester.pumpAndSettle();

    expect(paywalls, 1);
    verifyNever(() => detail.copyOnceReady(any()));
    expect(find.text('Start this program'), findsOneWidget);

    paywallAnswers = [true];
    await tester.tap(find.text('Start this program'));
    await tester.pumpAndSettle();
    expect(paywalls, 2);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
  });

  testWidgets('Premium bought on the locked program\'s paywall skips the '
      'limit check', (tester) async {
    atLimit();
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());

    await tester.tap(find.text('Start this program'));
    await tester.pumpAndSettle();

    expect(paywalls, 1);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);
  });

  testWidgets('Start on a premium program opens the paywall; closed, the '
      'suggestion is passed without the onboarding paywall', (tester) async {
    paywallAnswers = [false];
    await pump(tester, programs: [paid], detailState: locked());

    await tester.tap(find.text('Start this program'));
    await tester.pumpAndSettle();

    expect(paywalls, 1);
    expect(find.text('at /today'), findsOneWidget);
    expect(onboardingPaywalls, 0);
    verifyNever(() => detail.copyOnceReady(any()));
  });

  ForgeButton startButton(WidgetTester tester) => tester.widget<ForgeButton>(
    find.widgetWithText(ForgeButton, 'Start this program'),
  );

  testWidgets('subscribed on that paywall, the program is saved once it '
      'unlocks and opens', (tester) async {
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());

    await tester.tap(find.text('Start this program'));
    await tester.pump();
    expect(paywalls, 1);
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(1);

    // Start spins while the copy waits for the program to unlock.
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
    // Leaving as Start does: the onboarding paywall's turn (not due for a
    // subscriber).
    expect(onboardingPaywalls, 1);
  });

  testWidgets('subscribed, but the server never unlocks the program: '
      'Start stops spinning, says so and tries again', (tester) async {
    paywallAnswers = [true];
    await pump(tester, programs: [paid], detailState: locked());
    await tester.tap(find.text('Start this program'));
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

    await tester.tap(find.text('Start this program'));
    await tester.pump();
    verify(() => detail.copyOnceReady(CopyIntent.keep)).called(2);
    expect(paywalls, 1);
  });

  testWidgets('nothing to suggest goes straight to Today', (tester) async {
    await pump(
      tester,
      programs: [card('home', profile: EquipmentProfile.homeGym)],
      detailState: locked(),
    );

    expect(find.text('at /today'), findsOneWidget);
    expect(onboardingPaywalls, 1);
  });
}
