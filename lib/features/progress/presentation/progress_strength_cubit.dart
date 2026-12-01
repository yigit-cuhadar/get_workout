import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/progress_usecases.dart';

enum ProgressStrengthStatus { loading, ready, failure }

/// An exercise the Strength card can be set to show.
class StrengthChoice extends Equatable {
  const StrengthChoice({
    required this.exercise,
    required this.sessions,
    this.mostPopular = false,
  });

  final Exercise exercise;

  /// Its workouts with an e1RM in the last [strengthCardWeeks] weeks.
  final int sessions;

  /// What "Automatic" shows: the most popular exercise in the catalogue
  /// among the choices.
  final bool mostPopular;

  @override
  List<Object?> get props => [exercise, sessions, mostPopular];
}

class ProgressStrengthState extends Equatable {
  const ProgressStrengthState({
    this.status = ProgressStrengthStatus.loading,
    this.highlight,
    this.exercise,
    this.trained = false,
    this.choices = const [],
    this.picked,
  });

  final ProgressStrengthStatus status;

  /// The exercise the card shows with its estimated one-rep max: the
  /// user's pick, else the most popular one trained in the last
  /// [strengthCardWeeks] weeks, else the most recently trained.
  final StrengthHighlight? highlight;

  /// [highlight]'s exercise from the catalogue; null once it is no longer
  /// in it.
  final Exercise? exercise;

  /// The user has finished a workout, whether or not there is a
  /// [highlight].
  final bool trained;

  /// What the card can be set to, "Automatic" first in the sheet and these
  /// after it, in the order Automatic prefers them.
  final List<StrengthChoice> choices;

  /// The id of the pick in effect; null is automatic, also when the stored
  /// pick no longer is one of [choices].
  final String? picked;

  @override
  List<Object?> get props => [
    status,
    highlight,
    exercise,
    trained,
    choices,
    picked,
  ];
}

/// The Strength card of whoever is signed in, named from the catalogue,
/// for the Progress tab. Loading until its exercises are named or known to
/// be gone; a user change starts over. Until the settings arrive (or if
/// they never do) the card is automatic; the pick applies once loaded. A failed stream shows
/// as a failure until it delivers again, by itself or at once on [retry].
class ProgressStrengthCubit extends Cubit<ProgressStrengthState> {
  ProgressStrengthCubit({
    required WatchAuthUser watchAuthUser,
    required WatchStrengthHighlights watchHighlights,
    required this._catalogue,
    required this._settings,
  }) : super(const ProgressStrengthState()) {
    _follower = UserStreamFollower(
      userIds: watchAuthUser().map((user) => user?.id),
      watch: watchHighlights.call,
      onUser: (_) {
        _highlights = null;
        _failed = false;
        _publish();
      },
      onData: (highlights) {
        _highlights = highlights;
        _failed = false;
        _publish();
      },
      onError: (_) {
        _failed = true;
        _publish();
      },
      logTag: 'progress',
    );
    _subscriptions = [
      _catalogue.stream.listen((_) => _publish()),
      _settings.stream.listen((_) => _publish()),
    ];
  }

  final ExerciseCatalogueCubit _catalogue;
  final SettingsCubit _settings;
  late final UserStreamFollower<StrengthHighlights> _follower;
  late final List<StreamSubscription<Object?>> _subscriptions;
  StrengthHighlights? _highlights;
  bool _failed = false;

  void retry() {
    _follower.resume();
    if (_catalogue.state is CatalogueFailed) unawaited(_catalogue.retry());
  }

  /// Sets the card to exercise [id], or to automatic with null, saved to
  /// the settings. Compared with the stored pick, so Automatic also clears
  /// one the choices no longer hold.
  Future<void> select(String? id) async {
    final settings = _settings.state.settings;
    if (id == settings.strengthCardExerciseId) return;
    await _settings.update(settings.withStrengthCardExercise(id));
  }

  void _publish() {
    final highlights = _highlights;
    final catalogue = _catalogue.state;
    final settings = _settings.state;
    if (_failed || catalogue is CatalogueFailed) {
      return emit(
        const ProgressStrengthState(status: ProgressStrengthStatus.failure),
      );
    }
    if (highlights == null || catalogue is! CatalogueReady) {
      return emit(const ProgressStrengthState());
    }
    final byId = {for (final e in catalogue.exercises) e.id: e};
    // A custom exercise is not known to be gone before those load.
    bool unknown(String id) => !byId.containsKey(id) && !catalogue.knows(id);
    final candidates = highlights.candidates;
    if (candidates.any((c) => unknown(c.exerciseId))) {
      return emit(const ProgressStrengthState());
    }
    final sorted = strengthCandidatesByPopularity([
      for (final c in candidates)
        if (byId.containsKey(c.exerciseId)) c,
    ], popularityOf: (id) => byId[id]?.popularity);
    final choices = [
      for (final (i, c) in sorted.indexed)
        StrengthChoice(
          exercise: byId[c.exerciseId]!,
          sessions: c.sessions,
          mostPopular: i == 0 && byId[c.exerciseId]!.popularity != null,
        ),
    ];
    final stored = settings.settings.strengthCardExerciseId;
    final picked = choices.any((c) => c.exercise.id == stored) ? stored : null;
    final id =
        picked ??
        choices.firstOrNull?.exercise.id ??
        highlights.latest?.exerciseId;
    if (id != null && unknown(id)) return emit(const ProgressStrengthState());
    emit(
      ProgressStrengthState(
        status: ProgressStrengthStatus.ready,
        highlight: id == null ? null : highlights.of(id),
        exercise: byId[id],
        trained: highlights.trained,
        choices: choices,
        picked: picked,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _follower.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
