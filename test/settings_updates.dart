import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

/// A change that leaves the settings as they are, for `registerFallbackValue`.
UserSettings unchangedSettings(UserSettings settings) => settings;

/// What each `update` of the mocked [cubit], not read here before, makes of
/// the settings it has.
List<UserSettings> settingsUpdates(SettingsCubit cubit) => [
  for (final change in verify(() => cubit.update(captureAny())).captured)
    (change as UserSettings Function(UserSettings))(cubit.state.settings),
];
