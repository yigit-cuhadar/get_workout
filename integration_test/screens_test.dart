import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/main.dart' as app;
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

// The account tools/screens_account.sh (MobileAppForge) made on the dev
// project, seeded with tool/seed_demo.dart.
const _email = String.fromEnvironment('SCREENS_EMAIL');
const _password = String.fromEnvironment('SCREENS_PASSWORD');

/// The screens the walk opens, in order, by the name of their screenshot.
const _screens = {
  'today': Routes.today,
  'programs': Routes.programs,
  'catalogue': Routes.catalogue,
  'exercises': Routes.exercises,
  'progress': Routes.progress,
  'calendar': Routes.calendar,
  'body': Routes.body,
  'strength': Routes.strength,
  'profile': Routes.profile,
  'account': Routes.account,
  'calculators': Routes.calculators,
};

/// Lets [seconds] of real time pass: `pumpAndSettle` never returns on a
/// screen with a running animation.
Future<void> _wait(WidgetTester tester, {int seconds = 3}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens every screen of [_screens] signed in as the walk's account and
/// takes a screenshot of each. Run by the Screens workflow.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every screen opens', (tester) async {
    unawaited(app.main());
    while (!sl.isRegistered<SignInWithEmail>() ||
        find.byType(Navigator).evaluate().isEmpty) {
      await _wait(tester, seconds: 1);
    }
    final signedIn = await sl<SignInWithEmail>()((
      email: _email,
      password: _password,
    ));
    expect(signedIn.isOk, isTrue, reason: '$signedIn');
    await _wait(tester, seconds: 8);

    for (final MapEntry(key: name, value: path) in _screens.entries) {
      GoRouter.of(tester.element(find.byType(Navigator).first)).go(path);
      await _wait(tester);
      await binding.takeScreenshot(name);
    }
  });
}
