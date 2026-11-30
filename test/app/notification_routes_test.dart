import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/notifications/data/notification_payloads.dart';
import 'package:get_workout/features/notifications/domain/reminder_plan.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('the start is the splash, retry, email verification, onboarding and '
      'its suggestion', () {
    for (final location in [
      '',
      Routes.splash,
      Routes.startFailed,
      Routes.verifyEmail,
      Routes.onboarding,
      Routes.onboardingSignIn,
      Routes.afterOnboarding,
    ]) {
      expect(isPastStart(location), isFalse, reason: location);
    }
    for (final location in [
      Routes.today,
      Routes.profile,
      Routes.workout,
      Routes.calendar,
    ]) {
      expect(isPastStart(location), isTrue, reason: location);
    }
  });

  /// A router shaped like the app's: tabs in a shell, the workout pushed
  /// above them with its picker and exercise details above it.
  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    Widget page(GoRouterState state) => Text(state.uri.path);
    GoRoute route(String path, {List<RouteBase> routes = const []}) =>
        GoRoute(path: path, builder: (_, state) => page(state), routes: routes);
    final router = GoRouter(
      initialLocation: Routes.today,
      routes: [
        GoRoute(path: '/', redirect: (_, _) => Routes.today),
        route(Routes.splash),
        route(Routes.onboarding, routes: [route('sign-in')]),
        route(
          Routes.workout,
          routes: [route('pick'), route('exercises/:exerciseId')],
        ),
        route(Routes.paywall),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(routes: [route(Routes.today)]),
            StatefulShellBranch(
              routes: [
                route(
                  Routes.progress,
                  routes: [
                    route('body', routes: [route('measure')]),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    return router;
  }

  List<String> open(GoRouter router) =>
      openLocations(router.routerDelegate.currentConfiguration);

  testWidgets('open pages include those pushed, the one in front last', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    expect(open(router).last, Routes.today);

    unawaited(router.push(Routes.workout));
    await tester.pumpAndSettle();
    expect(open(router), [Routes.today, Routes.workout]);
    // What the stack's uri says: the tab under the pushed page.
    expect(router.routerDelegate.currentConfiguration.uri.path, Routes.today);

    unawaited(router.push('${Routes.workout}/pick'));
    await tester.pumpAndSettle();
    expect(open(router).last, '${Routes.workout}/pick');
  });

  group('with the workout open', () {
    for (final above in [
      null,
      '${Routes.workout}/pick',
      Routes.workoutExercise('ex_squat'),
      Routes.paywall,
    ]) {
      testWidgets('${above ?? 'in front'}: taps keep it', (tester) async {
        final router = await pumpRouter(tester);
        unawaited(router.push(Routes.workout));
        await tester.pumpAndSettle();
        if (above != null) {
          unawaited(router.push(above));
          await tester.pumpAndSettle();
        }

        expect(lockScreenDestination(open(router), inProgress: true), isNull);
        expect(selfEndedDestination(open(router)), isNull);
        expect(
          notificationDestination(NotificationTarget.workout, open(router)),
          isNull,
        );
      });
    }
  });

  testWidgets('without it, a lock-screen tap pushes it, a reminder goes to '
      'Today', (tester) async {
    final router = await pumpRouter(tester);
    router.go('${Routes.progress}/body');
    await tester.pumpAndSettle();

    expect(
      lockScreenDestination(open(router), inProgress: true),
      Routes.workout,
    );
    expect(
      notificationDestination(NotificationTarget.workout, open(router)),
      Routes.today,
    );
    expect(selfEndedDestination(open(router)), Routes.workout);
    // One left behind with no workout in progress only opens the app.
    expect(lockScreenDestination(open(router), inProgress: false), isNull);
  });

  testWidgets('a measurement reminder opens a new measurement day, unless '
      'one is open', (tester) async {
    final router = await pumpRouter(tester);
    expect(
      notificationDestination(NotificationTarget.measurement, open(router)),
      Routes.bodyMeasureNew,
    );
    router.go(Routes.bodyMeasureNew);
    await tester.pumpAndSettle();
    expect(
      notificationDestination(NotificationTarget.measurement, open(router)),
      isNull,
    );
  });

  test('announcements lead to Today', () {
    expect(
      notificationDestination(NotificationTarget.announcement, [Routes.steps]),
      Routes.today,
    );
  });

  testWidgets('an announcement opens a link this version knows', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    final routes = router.configuration;
    Destination? to(String? link) =>
        announcementDestination(link, routes, open(router));

    expect(to('${Routes.progress}/body'), (
      to: '${Routes.progress}/body',
      push: false,
    ));
    // Above the tabs: pushed, so closing it returns.
    expect(to(Routes.paywall), (to: Routes.paywall, push: true));
    expect(to(Routes.workoutExercise('ex_squat')), (
      to: Routes.workoutExercise('ex_squat'),
      push: true,
    ));
    for (final link in [
      null,
      '/no-such-page',
      '${Routes.progress}/x/y',
      // go_router cannot read these.
      '${Routes.progress}/%E0%A4%A',
      '${Routes.progress}/%',
      // Not past the start.
      '/',
      Routes.splash,
      Routes.onboarding,
      Routes.onboardingSignIn,
    ]) {
      expect(to(link), (to: Routes.today, push: false), reason: link);
    }
  });

  testWidgets('an announcement never pushes a page open already', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    Destination? to(String link) =>
        announcementDestination(link, router.configuration, open(router));

    unawaited(router.push(Routes.paywall));
    await tester.pumpAndSettle();
    expect(to(Routes.paywall), isNull);

    router.go(Routes.today);
    unawaited(router.push(Routes.workout));
    await tester.pumpAndSettle();
    expect(to(Routes.workout), isNull);
    expect(to(Routes.workoutExercise('ex_squat')), isNull);
    expect(to(Routes.paywall), (to: Routes.paywall, push: true));
  });

  test('an announcement payload is its link when it is a path in the app', () {
    for (final payload in [
      Routes.programs,
      Routes.catalogueProgram('p1'),
      Routes.exerciseListOf(Muscle.pec),
    ]) {
      expect(
        NotificationPayloads.targetOf(payload),
        NotificationTarget.announcement,
      );
      expect(NotificationPayloads.linkOf(payload), payload);
    }
    for (final payload in [
      NotificationPayloads.announcement,
      '//evil.com/programs',
      '${Routes.catalogue}/%E0%A4%A',
      'https://evil.com',
      'programs',
    ]) {
      expect(
        NotificationPayloads.targetOf(payload),
        NotificationTarget.announcement,
        reason: payload,
      );
      expect(NotificationPayloads.linkOf(payload), isNull, reason: payload);
    }
    expect(
      NotificationPayloads.linkOf(
        NotificationPayloads.reminder(ReminderKind.workout),
      ),
      isNull,
    );
  });
}
