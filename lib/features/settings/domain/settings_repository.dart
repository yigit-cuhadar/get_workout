import 'package:forge_core/forge_core.dart';

import 'user_settings.dart';

abstract interface class SettingsRepository {
  /// Emits the settings of user [uid], filling anything not stored with the
  /// defaults, and again on every change. Errors arrive as [Failure]s,
  /// after which it has to be watched again; one is that an account's
  /// settings were never loaded on this device and there is no connection.
  Stream<UserSettings> watchSettings(String uid);

  /// Stores what [settings] changes [from] what the user was shown, and
  /// nothing else, so whatever is stored besides stays. Never the tips seen
  /// (see [markTipSeen]) or the progression steps.
  Future<Result<void>> saveSettings(
    String uid,
    UserSettings settings, {
    required UserSettings from,
  });

  /// Adds [tip] to the tips user [uid] has seen, keeping every other one,
  /// also those set elsewhere meanwhile or unknown to this app version.
  Future<Result<void>> markTipSeen(String uid, Tip tip);

  /// Stores [kg] as the weight step user [uid] picked for [exerciseId]'s
  /// progression, or with null removes the pick (Automatic), leaving every
  /// other exercise's.
  Future<Result<void>> saveProgressionStep(
    String uid,
    String exerciseId,
    double? kg,
  );
}
