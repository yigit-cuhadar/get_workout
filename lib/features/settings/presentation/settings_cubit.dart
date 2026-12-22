import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../domain/settings_usecases.dart';
import '../domain/user_settings.dart';

class SettingsState extends Equatable {
  const SettingsState(this.settings, {this.failure, this.loaded = false});

  final UserSettings settings;

  /// The signed-in user's own settings have arrived; until then [settings]
  /// are the device defaults with what the user changed since, and no
  /// first-use tip shows.
  final bool loaded;

  /// Set when the last update failed; [settings] then still hold the values
  /// from before it.
  final Failure? failure;

  @override
  List<Object?> get props => [settings, failure, loaded];
}

/// App-wide settings of whoever is signed in. Shows the device defaults until
/// the current user's stored settings arrive, also after every user change.
/// A failed read is retried with backoff; the last known settings stay in
/// use meanwhile.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required WatchAuthUser watchAuthUser,
    required WatchSettings watchSettings,
    required this._updateSettings,
    required this._markTipSeen,
    required UserSettings defaults,
    Duration retryDelay = const Duration(seconds: 1),
  }) : super(SettingsState(defaults)) {
    _follower = UserStreamFollower(
      userIds: watchAuthUser().map((user) => user?.id),
      watch: watchSettings.call,
      onUser: (_) {
        // Never show, or build an update on, the previous user's settings.
        final reset = SettingsState(defaults);
        if (state != reset) emit(reset);
      },
      onData: (settings) => emit(SettingsState(settings, loaded: true)),
      logTag: 'settings',
      retryDelay: retryDelay,
    );
  }

  final UpdateSettings _updateSettings;
  final MarkTipSeen _markTipSeen;
  late final UserStreamFollower<UserSettings> _follower;

  /// Stores what [settings] changes. The change shows up through the
  /// settings stream (immediately, from Firestore's local cache); only a
  /// failure is emitted here.
  ///
  /// Before the user's own settings are loaded it is shown at once and lands
  /// on top of whatever they have stored. An edited list would replace the
  /// stored one there, so that fails instead.
  Future<void> update(UserSettings settings) async {
    final uid = _follower.uid;
    final shown = state.settings;
    if (uid == null || settings == shown) return;
    _follower.resume();
    if (!state.loaded) {
      if (settings.editsListOf(shown)) {
        // Clears the failure told before, so this one is told too.
        emit(SettingsState(shown));
        const failure = NetworkFailure('settings not loaded');
        return emit(SettingsState(shown, failure: failure));
      }
      emit(SettingsState(settings));
    }
    final result = await _updateSettings((
      uid: uid,
      from: shown,
      settings: settings,
    ));
    _report(result, uid, unloaded: shown);
  }

  /// Notes that [tip] needs showing no more, once the user's settings are
  /// known; it shows up through the settings stream.
  Future<void> tipSeen(Tip tip) async {
    final uid = _follower.uid;
    if (uid == null || !state.loaded) return;
    if (state.settings.seenTips.contains(tip)) return;
    _follower.resume();
    _report(await _markTipSeen((uid: uid, tip: tip)), uid);
  }

  /// Emits a failed [result], with the settings [unloaded] when the user's
  /// own have still not arrived. A failure for a previous user says nothing
  /// about the current one.
  void _report(Result<void> result, String uid, {UserSettings? unloaded}) {
    final failure = result.failureOrNull;
    if (failure == null || isClosed || _follower.uid != uid) return;
    emit(
      SettingsState(
        state.loaded ? state.settings : unloaded ?? state.settings,
        failure: failure,
        loaded: state.loaded,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _follower.cancel();
    return super.close();
  }
}
