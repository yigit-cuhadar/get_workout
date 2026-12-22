import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/settings/presentation/settings_failure_notice.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../loaded_settings.dart';

void main() {
  testWidgets('a change not saved is told once, whatever pages are open, and '
      'again when it fails again', (tester) async {
    final settings = UserSettings.defaultsFor(null);
    final states = StreamController<SettingsState>();
    addTearDown(states.close);
    final cubit = loadedSettings();
    whenListen(cubit, states.stream, initialState: SettingsState(settings));
    final navigator = GlobalKey<NavigatorState>();
    // Where lib/app/app.dart has it: around every page.
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          navigatorKey: navigator,
          theme: AppPreset.slate.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => SettingsFailureNotice(child: child!),
          home: const Scaffold(body: Text('Profile')),
        ),
      ),
    );
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Bar and plates')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final notice = find.text("Couldn't save settings. Try again");

    for (var i = 0; i < 2; i++) {
      states
        ..add(SettingsState(settings))
        ..add(SettingsState(settings, failure: const NetworkFailure()));
      await tester.pumpAndSettle();
      expect(notice, findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
    }
  });
}
