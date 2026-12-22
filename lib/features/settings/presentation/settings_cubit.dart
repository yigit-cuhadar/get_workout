import 'dart:async';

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
        _firstRead = Completer();
        // Never show, or build an update on, the previous user's settings.
        final reset = SettingsState(defaults);
        if (state != reset) emit(reset);
      },
      onData: (settings) {
        emit(SettingsState(settings, loaded: true));
        _readOnce();
      },
      onError: (_) => _readOnce(),
      logTag: 'settings',
      retryDelay: retryDelay,
    );
  }

  final UpdateSettings _updateSettings;
  final MarkTipSeen _markTipSeen;
  late final UserStreamFollower<UserSettings> _follower;
  var _firstRead = Completer<void>();

  /// Completes once the current user's settings are loaded, or could not be
  /// at the first try.
  Future<void> get firstRead => _firstRead.future;

  void _readOnce() {
    if (!_firstRead.isCompleted) _firstRead.complete();
  }

  /// Stores what [change] makes of the settings as they are now, which may
  /// be newer than those a page or an open sheet shows. The change shows up
  /// through the settings stream (immediately, from Firestore's local
  /// cache); only a failure is emitted here.
  ///
  /// Before the user's own settings are loaded it is shown at once and lands
  /// on top of whatever they have stored. What would replace a stored value
  /// the user has not seen ([UserSettings.buildsOn]) fails instead.
  Future<void> update(
    UserSettings Function(UserSettings settings) change,
  ) async {
    final uid = _follower.uid;
    final shown = state.settings;
    final settings = change(shown);
    if (uid == null || settings == shown) return;
    _follower.resume();
    // Clears the failure told before, so that the next one is told too.
    if (state.failure != null) emit(SettingsState(shown, loaded: state.loaded));
    if (!state.loaded) {
      if (settings.buildsOn(shown)) {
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

  /// Stores the units shown even where they are the device's defaults, so
  /// that another region set on the phone does not change them. Does nothing
  /// before the user's own are known.
  Future<void> keepUnits() async {
    final uid = _follower.uid;
    if (uid == null || !state.loaded) return;
    final settings = state.settings;
    // Only what differs is stored: from the other units, both do.
    final others = settings.copyWith(
      weightUnit: settings.weightUnit == WeightUnit.kg
          ? WeightUnit.lb
          : WeightUnit.kg,
      lengthUnit: settings.lengthUnit == LengthUnit.cm
          ? LengthUnit.inch
          : LengthUnit.cm,
    );
    _report(
      await _updateSettings((uid: uid, from: others, settings: settings)),
      uid,
    );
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
