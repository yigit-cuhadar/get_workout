import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../../../core/set_changes.dart';
import '../domain/exercise_usecases.dart';
import '../domain/vocabulary.dart';

class EquipmentState extends Equatable {
  const EquipmentState(this.owned, {this.failure, this.loaded = false});

  /// The equipment the user owns, without bodyweight; null until they have
  /// chosen.
  final Set<Equipment>? owned;

  /// The current user's choice has arrived; until then [owned] is null
  /// whatever they have stored.
  final bool loaded;

  /// Set when the last save failed; [owned] then still holds the values from
  /// before it.
  final Failure? failure;

  @override
  List<Object?> get props => [owned, failure, loaded];
}

/// The equipment of whoever is signed in. Unknown (null) until the current
/// user's choice arrives, also after every user change.
class EquipmentCubit extends Cubit<EquipmentState> {
  EquipmentCubit({
    required WatchAuthUser watchAuthUser,
    required WatchOwnedEquipment watchEquipment,
    required this._saveEquipment,
    Duration retryDelay = const Duration(seconds: 1),
  }) : super(const EquipmentState(null)) {
    _follower = UserStreamFollower(
      userIds: watchAuthUser().map((user) => user?.id),
      watch: watchEquipment.call,
      // Never show the previous user's equipment.
      onUser: (_) {
        const reset = EquipmentState(null);
        if (state != reset) emit(reset);
      },
      onData: (owned) => emit(EquipmentState(owned, loaded: true)),
      logTag: 'equipment',
      retryDelay: retryDelay,
    );
  }

  final SaveOwnedEquipment _saveEquipment;
  late final UserStreamFollower<Set<Equipment>?> _follower;

  /// Stores what the user [picked] in a picker that [opened] with this
  /// state's equipment. The change shows up through the equipment stream
  /// (immediately, from Firestore's local cache); only a failure is emitted
  /// here. One is that [opened] was not loaded: the pick would replace what
  /// the user has stored without having seen it.
  Future<void> save(
    Set<Equipment> picked, {
    required EquipmentState opened,
  }) async {
    final uid = _follower.uid;
    if (uid == null) return;
    _follower.resume();
    // Clears the failure told before, so that the next one is told too.
    if (state.failure != null) {
      emit(EquipmentState(state.owned, loaded: state.loaded));
    }
    if (!opened.loaded) {
      const failure = NetworkFailure('equipment not loaded');
      return emit(
        EquipmentState(state.owned, failure: failure, loaded: state.loaded),
      );
    }
    final result = await _saveEquipment((
      uid: uid,
      equipment: (state.owned ?? const {}).withChanges(
        opened: opened.owned ?? const {},
        picked: picked,
      ),
    ));
    // A write for a previous user says nothing about the current one.
    if (isClosed || _follower.uid != uid) return;
    if (result.failureOrNull case final failure?) {
      emit(EquipmentState(state.owned, failure: failure, loaded: state.loaded));
    }
  }

  @override
  Future<void> close() async {
    await _follower.cancel();
    return super.close();
  }
}
