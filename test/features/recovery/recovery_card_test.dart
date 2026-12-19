import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/recovery/domain/recovery.dart';
import 'package:get_workout/features/recovery/presentation/recovery_card.dart';
import 'package:get_workout/features/recovery/presentation/recovery_cubit.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';
import '../../fake_body_model.dart';

class _RecoveryCubit extends MockCubit<RecoveryState>
    implements RecoveryCubit {}

class _EntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  final now = DateTime(2026, 11, 11, 12);

  /// [sets] done just now: of chest, with the triceps assisting.
  Recovery trained(int sets) => recoveryOf([
    Workout(
      id: 'w',
      startedAt: now,
      finishedAt: now,
      name: 'Push',
      exercises: [
        WorkoutExercise(
          exerciseId: 'bench',
          name: 'Bench',
          loggingType: LoggingType.weightReps,
          mainMuscles: const [Muscle.pec],
          secondaryMuscles: const [Muscle.triceps],
          sets: [
            for (var i = 0; i < sets; i++)
              const WorkoutSet(weightKg: 60, reps: 8, done: true),
          ],
        ),
      ],
    ),
  ], now: now);

  late _RecoveryCubit cubit;
  late RecordingTelemetry telemetry;

  setUp(() {
    cubit = _RecoveryCubit();
    telemetry = RecordingTelemetry();
    when(cubit.retry).thenReturn(null);
  });

  void show(RecoveryState state) => when(() => cubit.state).thenReturn(state);

  RecoveryState ready(int sets) =>
      RecoveryState(status: RecoveryStatus.ready, recovery: trained(sets));

  Future<void> pump(
    WidgetTester tester, {
    EntitlementState premium = const EntitlementActive(
      Entitlement(isActive: true),
    ),
  }) async {
    tester.view
      ..physicalSize = const Size(1200, 4800)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final entitlement = _EntitlementCubit();
    when(() => entitlement.state).thenReturn(premium);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: RecoveryCard()),
        ),
        GoRoute(path: '/paywall', builder: (_, _) => const Text('at /paywall')),
        GoRoute(
          path: Routes.recovery,
          builder: (_, _) => const Text('at the recovery page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RecoveryCubit>.value(value: cubit),
          BlocProvider<EntitlementCubit>.value(value: entitlement),
          BlocProvider<BodyModelCubit>.value(value: failingBodyModel()),
          RepositoryProvider<Analytics>.value(value: Analytics(telemetry)),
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

  testWidgets('Premium: the key and the most fatigued muscle with its time', (
    tester,
  ) async {
    show(ready(4));
    await pump(tester);

    expect(find.text('Recovery'), findsOneWidget);
    expect(find.byType(LockedContent), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Recovering'), findsOneWidget);
    expect(find.text('Tired'), findsOneWidget);
    expect(find.text('Chest tired · ready in about 54\u00a0h'), findsOneWidget);
    expect(find.text('Your recovery map'), findsNothing);
  });

  testWidgets('a recovering muscle says so', (tester) async {
    show(ready(2));
    await pump(tester);

    expect(
      find.text('Chest recovering · ready in about 36\u00a0h'),
      findsOneWidget,
    );
  });

  testWidgets('nothing trained: everything is ready', (tester) async {
    show(ready(0));
    await pump(tester);
    expect(find.text('Everything is ready'), findsOneWidget);
  });

  testWidgets('a tap opens the recovery page', (tester) async {
    show(ready(4));
    await pump(tester);

    await tester.tap(find.text('Chest tired · ready in about 54\u00a0h'));
    await tester.pumpAndSettle();

    expect(find.text('at the recovery page'), findsOneWidget);
  });

  testWidgets('a free user sees the models behind the lock and the key, '
      'with the overlay the only line; Get Premium opens the paywall', (
    tester,
  ) async {
    show(ready(4));
    await pump(tester, premium: const EntitlementInactive());

    expect(find.text('Recovery'), findsOneWidget);
    expect(find.text('Your recovery map'), findsOneWidget);
    expect(
      find.text('See which muscles are ready to train with Premium.'),
      findsOneWidget,
    );
    expect(find.text('Tired'), findsOneWidget);
    // The overlay already says what the map is; no second line under it.
    expect(find.text('Which muscles are ready to train today'), findsNothing);
    expect(find.textContaining('ready in about'), findsNothing);

    await tester.tap(find.text('Get Premium'));
    await tester.pumpAndSettle();

    expect(find.text('at /paywall'), findsOneWidget);
    expect(telemetry.logged, [
      [
        'premium_lock_tap',
        {'feature': 'recovery'},
      ],
    ]);
  });

  testWidgets('a free user can still open the page from the card', (
    tester,
  ) async {
    show(ready(4));
    await pump(tester, premium: const EntitlementInactive());

    await tester.tap(find.text('Recovery'));
    await tester.pumpAndSettle();

    expect(find.text('at the recovery page'), findsOneWidget);
  });

  testWidgets('an unknown status shows the title only, no lock', (
    tester,
  ) async {
    show(ready(4));
    await pump(tester, premium: const EntitlementUnknown());

    expect(find.text('Recovery'), findsOneWidget);
    expect(find.byType(LockedContent), findsNothing);
    expect(find.text('Your recovery map'), findsNothing);
    expect(find.textContaining('ready in about'), findsNothing);
    expect(find.text('Get Premium'), findsNothing);
  });

  testWidgets('while loading only the title shows, even locked', (
    tester,
  ) async {
    show(const RecoveryState());
    await pump(tester, premium: const EntitlementInactive());

    expect(find.text('Recovery'), findsOneWidget);
    expect(find.byType(LockedContent), findsNothing);
    expect(find.text('Your recovery map'), findsNothing);
  });

  testWidgets('a failed read says so and retries', (tester) async {
    show(const RecoveryState(status: RecoveryStatus.failure));
    await pump(tester);

    expect(find.text('Couldn\'t load your recovery'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(cubit.retry).called(1);
  });
}
