import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/keep_screen_on.dart';

import '../fixtures.dart';

class _MockWorkout extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

class _MockSettings extends MockCubit<SettingsState> implements SettingsCubit {}

void main() {
  testWidgets('a workout in progress keeps the screen on, one the server '
      'refused does not', (tester) async {
    // The plugin's pigeon channel; the message ends with its one bool,
    // which the standard codec writes as 1 for true.
    final asked = <bool>[];
    const channel =
        'dev.flutter.pigeon.wakelock_plus_platform_interface'
        '.WakelockPlusApi.toggle';
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(channel, (
      message,
    ) async {
      asked.add(message!.getUint8(message.lengthInBytes - 1) == 1);
      return const StandardMessageCodec().encodeMessage([null]);
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        channel,
        null,
      ),
    );
    final training = ActiveWorkoutState(
      status: WorkoutStatus.active,
      workout: workout('w1', [
        exercise('squat', [lift(100, 5)]),
      ]),
    );
    final states = StreamController<ActiveWorkoutState>();
    addTearDown(states.close);
    final active = _MockWorkout();
    whenListen(active, states.stream, initialState: training);
    final settings = _MockSettings();
    whenListen(
      settings,
      const Stream<SettingsState>.empty(),
      initialState: const SettingsState(
        UserSettings(weightUnit: WeightUnit.kg, lengthUnit: LengthUnit.cm),
      ),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ActiveWorkoutCubit>.value(value: active),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: const KeepScreenOn(child: SizedBox()),
      ),
    );
    expect(asked, [true]);

    states.add(training.copyWith(keptEnd: () => DateTime(2026, 11, 11, 19)));
    await tester.pump();
    await tester.pump();
    expect(asked, [true, false]);
  });
}
