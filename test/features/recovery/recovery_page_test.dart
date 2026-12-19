import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/recovery/domain/recovery.dart';
import 'package:get_workout/features/recovery/presentation/recovery_cubit.dart';
import 'package:get_workout/features/recovery/presentation/recovery_page.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';
import '../../fake_body_model.dart';

class _RecoveryCubit extends MockCubit<RecoveryState>
    implements RecoveryCubit {}

class _BodyModelCubit extends MockCubit<BodyModelState>
    implements BodyModelCubit {}

class _EntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

void main() {
  final now = DateTime(2026, 11, 11, 12);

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
    when(cubit.refreshNow).thenReturn(null);
    when(cubit.close).thenAnswer((_) async {});
    sl.registerFactory<RecoveryCubit>(() => cubit);
  });

  tearDown(() => sl.reset());

  RecoveryState ready(int sets) =>
      RecoveryState(status: RecoveryStatus.ready, recovery: trained(sets));

  Future<void> pump(
    WidgetTester tester,
    RecoveryState state, {
    EntitlementState premium = const EntitlementActive(
      Entitlement(isActive: true),
    ),
    Model3D? body,
  }) async {
    final bodyModel = body == null ? failingBodyModel() : _BodyModelCubit();
    if (bodyModel case final _BodyModelCubit mock) {
      when(() => mock.state).thenReturn(BodyModelReady(body!, Sex.male));
      when(mock.load).thenAnswer((_) async {});
    }
    when(() => cubit.state).thenReturn(state);
    tester.view
      ..physicalSize = const Size(1200, 4800)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final entitlement = _EntitlementCubit();
    when(() => entitlement.state).thenReturn(premium);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const RecoveryPage()),
        GoRoute(path: '/paywall', builder: (_, _) => const Text('at /paywall')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<EntitlementCubit>.value(value: entitlement),
          BlocProvider<BodyModelCubit>.value(value: bodyModel),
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
    await tester.pump();
  }

  testWidgets('Premium: the muscles by state with their time, no lock', (
    tester,
  ) async {
    await pump(tester, ready(4));

    expect(find.byType(ForgeAppBar), findsOneWidget);
    expect(find.text('Recovery'), findsOneWidget);
    expect(find.text('Your recovery map'), findsNothing);
    for (final label in ['Tired', 'Recovering', 'Ready']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('Ready in about 54\u00a0h'), findsOneWidget);
    expect(find.text('Triceps'), findsOneWidget);
    expect(find.text('Ready in about 24\u00a0h'), findsOneWidget);
    expect(find.text('Lats'), findsOneWidget);
  });

  testWidgets('a free user sees the model behind the lock, its controls '
      'and key sharp, and no list', (tester) async {
    final body = await tester.runAsync(
      () async => Model3D.fromGlb(
        File('assets/models/body_male.glb').readAsBytesSync(),
      ),
    );
    await pump(
      tester,
      ready(4),
      premium: const EntitlementInactive(),
      body: body,
    );

    expect(find.text('Your recovery map'), findsOneWidget);
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Tired'), findsOneWidget);
    expect(find.text('Chest'), findsNothing);
    expect(find.textContaining('Ready in about'), findsNothing);

    await tester.tap(find.text('Get Premium'));
    await tester.pumpAndSettle();
    expect(find.text('at /paywall'), findsOneWidget);
  });

  testWidgets('an unknown status shows no lock and no list', (tester) async {
    await pump(tester, ready(4), premium: const EntitlementUnknown());

    expect(find.byType(LockedContent), findsNothing);
    expect(find.text('Your recovery map'), findsNothing);
    expect(find.text('Chest'), findsNothing);
  });

  testWidgets('loading shows no list, even locked', (tester) async {
    await pump(
      tester,
      const RecoveryState(),
      premium: const EntitlementInactive(),
    );

    expect(find.byType(LockedContent), findsNothing);
    expect(find.text('Chest'), findsNothing);
  });

  testWidgets('a failed read says so and retries', (tester) async {
    await pump(tester, const RecoveryState(status: RecoveryStatus.failure));

    expect(find.text('Couldn\'t load your recovery'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(cubit.retry).called(1);
  });

  testWidgets('nothing trained: everything is ready, only the ready list', (
    tester,
  ) async {
    await pump(tester, ready(0));

    expect(find.text('Everything is ready'), findsOneWidget);
    expect(find.text('Tired'), findsNothing);
    expect(find.text('Recovering'), findsNothing);
    expect(find.text('Chest'), findsOneWidget);
    expect(find.textContaining('Ready in about'), findsNothing);
  });
}
