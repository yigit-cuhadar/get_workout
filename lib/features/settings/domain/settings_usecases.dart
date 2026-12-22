import 'package:forge_core/forge_core.dart';

import 'settings_repository.dart';
import 'user_settings.dart';

typedef SettingsUpdate = ({
  String uid,
  UserSettings from,
  UserSettings settings,
});

class WatchSettings {
  const WatchSettings(this._repository);
  final SettingsRepository _repository;

  Stream<UserSettings> call(String uid) => _repository.watchSettings(uid);
}

class UpdateSettings implements UseCase<void, SettingsUpdate> {
  const UpdateSettings(this._repository);
  final SettingsRepository _repository;

  @override
  Future<Result<void>> call(SettingsUpdate params) =>
      _repository.saveSettings(params.uid, params.settings, from: params.from);
}

typedef TipSeen = ({String uid, Tip tip});

class MarkTipSeen implements UseCase<void, TipSeen> {
  const MarkTipSeen(this._repository);
  final SettingsRepository _repository;

  @override
  Future<Result<void>> call(TipSeen params) =>
      _repository.markTipSeen(params.uid, params.tip);
}

typedef ProgressionStepPick = ({String uid, String exerciseId, double? kg});

class SaveProgressionStep implements UseCase<void, ProgressionStepPick> {
  const SaveProgressionStep(this._repository);
  final SettingsRepository _repository;

  @override
  Future<Result<void>> call(ProgressionStepPick params) =>
      _repository.saveProgressionStep(params.uid, params.exerciseId, params.kg);
}
