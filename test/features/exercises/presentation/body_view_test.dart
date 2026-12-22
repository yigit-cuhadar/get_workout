import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/core/widgets/muscle_model.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/widgets/body_view.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/l10n/app_localizations.dart';

class _BodyModel extends MockCubit<BodyModelState> implements BodyModelCubit {
  @override
  Future<void> load() async {}
}

class _Settings extends MockCubit<SettingsState> implements SettingsCubit {
  _Settings(this._state);

  SettingsState _state;
  final updates = <UserSettings>[];

  @override
  SettingsState get state => _state;

  @override
  Future<void> update(
    UserSettings Function(UserSettings settings) change,
  ) async {
    final settings = change(_state.settings);
    updates.add(settings);
    _state = SettingsState(settings, loaded: true);
  }

  @override
  Future<void> tipSeen(Tip tip) async {}
}

void main() {
  late _Settings settings;

  Future<void> pump(WidgetTester tester, {required int plays}) async {
    final model = await tester.runAsync(
      () async => Model3D.fromGlb(
        File('assets/models/body_male.glb').readAsBytesSync(),
      ),
    );
    settings = _Settings(
      SettingsState(
        UserSettings.defaultsFor(null).copyWith(
          muscleHintPlays: plays,
          // The tip banner is its own thing; keep it out of the way.
          seenTips: {Tip.muscleModel},
        ),
        loaded: true,
      ),
    );
    final body = _BodyModel();
    whenListen(
      body,
      const Stream<BodyModelState>.empty(),
      initialState: BodyModelReady(model!, Sex.male),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<BodyModelCubit>.value(value: body),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: MaterialApp(
          theme: AppPreset.slate.lightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: BodyView()),
        ),
      ),
    );
  }

  Set<Muscle> lit(WidgetTester tester) =>
      tester.widget<MuscleModel>(find.byType(MuscleModel)).colors.keys.toSet();

  testWidgets('the first openings sweep the muscles head to toe, once', (
    tester,
  ) async {
    await pump(tester, plays: 0);
    await tester.pump();

    expect(lit(tester), {Muscle.trap});
    await tester.pump(const Duration(milliseconds: 50));
    expect(lit(tester), {Muscle.frontDelt});
    await tester.pump(const Duration(milliseconds: 50));
    expect(lit(tester), {Muscle.midDelt});

    // It counts the play as it starts, so three openings end it.
    expect(settings.updates.single.muscleHintPlays, 1);

    await tester.pump(const Duration(seconds: 1));
    expect(lit(tester), isEmpty);
  });

  testWidgets('after the third opening it stays still', (tester) async {
    await pump(tester, plays: muscleHintLimit);
    await tester.pump();

    expect(lit(tester), isEmpty);
    await tester.pump(const Duration(milliseconds: 50));
    expect(lit(tester), isEmpty);
    expect(settings.updates, isEmpty);
  });
}
