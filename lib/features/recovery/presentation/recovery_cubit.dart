import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../../programs/domain/calendar_date.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/active_workout_cubit.dart';
import '../domain/recovery.dart';
import '../domain/recovery_usecases.dart';

enum RecoveryStatus { loading, ready, failure }

class RecoveryState extends Equatable {
  const RecoveryState({
    this.status = RecoveryStatus.loading,
    this.recovery,
    this.failure,
  });

  final RecoveryStatus status;

  /// Set once ready.
  final Recovery? recovery;
  final Failure? failure;

  @override
  List<Object?> get props => [status, recovery, failure];
}

/// The recovery of whoever is signed in, for the Today card: the workouts
/// of the last 72 hours and the one in progress. Drops everything on a user
/// change. The fatigue moves with the clock, so [refreshNow] reads it
/// again when the app resumes.
class RecoveryCubit extends Cubit<RecoveryState> {
  RecoveryCubit({
    required WatchAuthUser watchAuthUser,
    required this._watchWorkouts,
    required this._getRecovery,
    required ActiveWorkoutCubit activeWorkout,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RecoveryState()) {
    _active = _activeOf(activeWorkout.state);
    _activeSubscription = activeWorkout.stream.listen((state) {
      final active = _activeOf(state);
      if (active == _active) return;
      _active = active;
      _publish();
    });
    _userSubscription = watchAuthUser()
        .map((user) => user?.id)
        .distinct()
        .listen((uid) {
          _uid = uid;
          _follow();
        });
  }

  final WatchRecoveryWorkouts _watchWorkouts;
  final GetRecovery _getRecovery;
  final DateTime Function() _clock;
  late final StreamSubscription<ActiveWorkoutState> _activeSubscription;
  late final StreamSubscription<String?> _userSubscription;
  StreamSubscription<List<Workout>>? _workoutsSubscription;
  Workout? _active;
  List<Workout>? _stored;
  String? _uid;
  int _generation = 0;
  CalendarDate? _followedDay;

  /// One the server refused counts at the end it had, not as running.
  static Workout? _activeOf(ActiveWorkoutState state) => state.inProgress
      ? state.workout?.copyWith(finishedAt: state.keptEnd)
      : null;

  /// Reads the fatigue again with the clock, the window of workouts too
  /// once the day has changed, and everything again after a failure.
  void refreshNow() {
    if (state.status == RecoveryStatus.failure) {
      _follow();
    } else if (CalendarDate.of(_clock()) != _followedDay) {
      _follow(keep: true);
    } else {
      _publish();
    }
  }

  /// Follows the workouts again after a failure.
  void retry() {
    if (state.status == RecoveryStatus.failure) _follow();
  }

  void _follow({bool keep = false}) {
    unawaited(_workoutsSubscription?.cancel());
    _workoutsSubscription = null;
    final generation = ++_generation;
    _followedDay = CalendarDate.of(_clock());
    if (!keep) {
      _stored = null;
      if (state != const RecoveryState()) emit(const RecoveryState());
    }
    final uid = _uid;
    if (uid == null) return;
    _workoutsSubscription = _watchWorkouts(uid).listen(
      (workouts) {
        // A stream already left may still deliver.
        if (generation != _generation) return;
        _stored = workouts;
        _publish();
      },
      onError: (Object error) {
        if (generation != _generation) return;
        emit(
          RecoveryState(
            status: RecoveryStatus.failure,
            failure: error is Failure ? error : UnknownFailure('$error', error),
          ),
        );
      },
    );
  }

  void _publish() {
    final stored = _stored;
    if (stored == null) return;
    emit(
      RecoveryState(
        status: RecoveryStatus.ready,
        recovery: _getRecovery(stored: stored, active: _active, now: _clock()),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _userSubscription.cancel();
    await _activeSubscription.cancel();
    await _workoutsSubscription?.cancel();
    return super.close();
  }
}
