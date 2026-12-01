import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../../profile/domain/profile_usecases.dart';
import '../../profile/domain/user_profile.dart';
import '../../programs/domain/program_usecases.dart';
import '../../strength/domain/strength.dart';
import '../domain/body_entry.dart';
import '../domain/body_stats.dart';
import '../domain/body_usecases.dart';

enum BodyListStatus { loading, ready, failure }

class BodyListState extends Equatable {
  const BodyListState({
    this.status = BodyListStatus.loading,
    this.entries = const [],
    this.photoFiles = const {},
    this.range = StrengthRange.weeks2,
    this.hasOlder = false,
    this.bodyFat = const {},
    this.writeRejected = false,
    this.premium,
  });

  final BodyListStatus status;

  /// Newest first.
  final List<BodyEntry> entries;

  /// The files of the photos on this device, by storage path. Filled in
  /// shortly after [entries].
  final Map<String, String> photoFiles;

  /// The chart's range.
  final StrengthRange range;

  /// Some entries are from before [StrengthRange.weeks2]: the range
  /// control shows.
  final bool hasOlder;

  /// The body fat of every entry it can be estimated for, by entry id,
  /// from the profile's sex and height; never stored.
  final Map<String, double> bodyFat;

  /// The server refused a save or delete that already looked done; tell the
  /// user, then call [BodyListCubit.rejectionShown].
  final bool writeRejected;

  /// Whether the user has Premium; null while not known.
  final bool? premium;

  /// [range] is Premium and the user is known not to have it: the chart
  /// shows locked.
  bool get rangeLocked => range.lockedFor(premium);

  BodyEntry? entry(String id) =>
      entries.where((entry) => entry.id == id).firstOrNull;

  BodyListState copyWith({
    Map<String, String>? photoFiles,
    bool? writeRejected,
  }) => BodyListState(
    status: status,
    entries: entries,
    photoFiles: photoFiles ?? this.photoFiles,
    range: range,
    hasOlder: hasOlder,
    bodyFat: bodyFat,
    writeRejected: writeRejected ?? this.writeRejected,
    premium: premium,
  );

  BodyListState withPremium(bool? premium) => BodyListState(
    status: status,
    entries: entries,
    photoFiles: photoFiles,
    range: range,
    hasOlder: hasOlder,
    bodyFat: bodyFat,
    writeRejected: writeRejected,
    premium: premium,
  );

  @override
  List<Object?> get props => [
    status,
    entries,
    photoFiles,
    range,
    hasOlder,
    bodyFat,
    writeRejected,
    premium,
  ];
}

/// The body entries of whoever is signed in, followed live, with their
/// body fat, which follows the profile's sex and height, and the range of
/// the Body chart, whose ones beyond [StrengthRange.weeks2] are Premium: it
/// is the chart that locks, so the range is kept as chosen. Starts over on
/// every user change.
class BodyListCubit extends Cubit<BodyListState> {
  BodyListCubit({
    required WatchAuthUser watchAuthUser,
    required WatchBodyEntries watchEntries,
    required WatchRejectedBodyWrites watchRejectedWrites,
    required WatchProfile watchProfile,
    required WatchPremium watchPremium,
    required this._findPhotos,
    required this._restorePhoto,
    required this._reconcilePhotos,
    required this._deleteEntry,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const BodyListState()) {
    _follower = UserStreamFollower(
      userIds: watchAuthUser().map((user) => user?.id),
      watch: watchEntries.call,
      onUser: (_) {
        _entries = null;
        _chosen = StrengthRange.weeks2;
        _publish();
      },
      onData: (entries) {
        _entries = entries;
        _publish();
        unawaited(_findFiles(entries));
        if (_follower.uid case final uid?) {
          unawaited(_reconcilePhotos(uid, entries));
        }
      },
      onError: (_) {
        _entries = null;
        emit(BodyListState(status: BodyListStatus.failure, premium: _premium));
      },
      logTag: 'body',
    );
    _profileFollower = UserStreamFollower(
      userIds: watchAuthUser().map((user) => user?.id),
      watch: watchProfile.call,
      onUser: (_) => _profile = null,
      onData: (profile) {
        _profile = profile;
        if (_entries != null) _publish();
      },
      logTag: 'body',
    );
    _premiumSubscription = watchPremium().listen(
      (premium) => emit(state.withPremium(_premium = premium)),
    );
    _rejectedSubscription = watchRejectedWrites().listen(
      (_) => emit(state.copyWith(writeRejected: true)),
    );
  }

  final FindBodyPhotos _findPhotos;
  final RestoreBodyPhoto _restorePhoto;
  final ReconcileBodyPhotos _reconcilePhotos;
  final _restoring = <String>{};
  final DeleteBodyEntry _deleteEntry;
  final DateTime Function() _clock;
  late final UserStreamFollower<List<BodyEntry>> _follower;

  /// A profile that fails to load leaves the last one in use.
  late final UserStreamFollower<UserProfile> _profileFollower;
  UserProfile? _profile;
  late final StreamSubscription<bool?> _premiumSubscription;
  late final StreamSubscription<Failure> _rejectedSubscription;
  bool? _premium;
  List<BodyEntry>? _entries;
  StrengthRange _chosen = StrengthRange.weeks2;

  void retry() => _follower.resume();

  void rejectionShown() => emit(state.copyWith(writeRejected: false));

  void selectRange(StrengthRange range) {
    _chosen = range;
    if (_entries != null) _publish();
  }

  /// Fetches those of [paths] that are not on this device from the backup,
  /// e.g. on a new phone; call for the photos a page shows. Those that come
  /// back join [BodyListState.photoFiles].
  Future<void> restore(Iterable<String> paths) async {
    final uid = _follower.uid;
    final missing = [
      for (final path in paths.toSet())
        if (!state.photoFiles.containsKey(path) && _restoring.add(path)) path,
    ];
    if (missing.isEmpty) return;
    final found = await Future.wait(missing.map(_restorePhoto.call));
    _restoring.removeAll(missing);
    if (isClosed || uid != _follower.uid) return;
    emit(
      state.copyWith(
        photoFiles: {
          ...state.photoFiles,
          for (final (i, path) in missing.indexed) path: ?found[i],
        },
      ),
    );
  }

  /// Deletes [entry] and its photos; null when that started, else why not.
  Future<Failure?> delete(BodyEntry entry) async {
    final uid = _follower.uid;
    if (uid == null) return const AuthFailure('signed out');
    return (await _deleteEntry((uid: uid, entry: entry))).failureOrNull;
  }

  void _publish() {
    final entries = _entries;
    if (entries == null) {
      emit(
        BodyListState(writeRejected: state.writeRejected, premium: _premium),
      );
      return;
    }
    final now = _clock();
    emit(
      BodyListState(
        status: BodyListStatus.ready,
        entries: entries,
        photoFiles: state.photoFiles,
        range: _chosen,
        hasOlder: hasEntryBefore(
          entries,
          range: StrengthRange.weeks2,
          now: now,
        ),
        bodyFat: bodyFatByEntry(
          entries,
          sex: _profile?.sex,
          heightCm: _profile?.heightCm,
        ),
        writeRejected: state.writeRejected,
        premium: _premium,
      ),
    );
  }

  /// Files a [restore] finished meanwhile are kept: it may have stored
  /// them after the look here.
  Future<void> _findFiles(List<BodyEntry> entries) async {
    final paths = [for (final entry in entries) ...entry.photos.values];
    final files = await _findPhotos(paths);
    // A newer snapshot or another user has taken over meanwhile.
    if (isClosed || !identical(entries, _entries)) return;
    emit(
      state.copyWith(
        photoFiles: {
          for (final path in paths)
            path: ?(files[path] ?? state.photoFiles[path]),
        },
      ),
    );
  }

  @override
  Future<void> close() async {
    await _follower.cancel();
    await _profileFollower.cancel();
    await _premiumSubscription.cancel();
    await _rejectedSubscription.cancel();
    return super.close();
  }
}
