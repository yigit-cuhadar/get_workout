import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';

import '../../profile/domain/user_profile.dart';
import '../domain/exercise.dart';
import '../domain/exercise_thumbnail.dart';
import '../domain/exercise_usecases.dart';
import 'body_model_cubit.dart';

/// The thumbnails drawn so far, by exercise id: the PNG, or null for an
/// exercise without an animation. An exercise not in it is still being
/// drawn, or failed.
class ExerciseThumbnailsState extends Equatable {
  const ExerciseThumbnailsState(this.images, this.revision);

  final Map<String, Uint8List?> images;

  /// Counts changes, so Equatable need not compare the pictures' bytes.
  final int revision;

  @override
  List<Object?> get props => [revision];
}

/// Draws the thumbnails of the exercise rows on screen, a few at a time and
/// never twice: a row [watch]es its exercise while it shows, and the oldest
/// watched exercise without a picture is drawn next. Rows that scroll away
/// before their turn are dropped from the queue. A pause after each picture
/// leaves the main isolate to scrolling.
///
/// The pictures are of the user's body, from [BodyModelCubit], and in the
/// style the rows ask for; a change of either discards them and draws the
/// watched rows again.
class ExerciseThumbnailCubit extends Cubit<ExerciseThumbnailsState> {
  ExerciseThumbnailCubit({
    required this._getThumbnail,
    required this._body,
    required this._pause,
    this._concurrency = 2,
  }) : super(const ExerciseThumbnailsState({}, 0)) {
    _bodyChanges = _body.stream.listen(_onBody);
    _onBody(_body.state);
  }

  final GetExerciseThumbnail _getThumbnail;
  final BodyModelCubit _body;
  final Future<void> Function() _pause;
  final int _concurrency;

  late final StreamSubscription<BodyModelState> _bodyChanges;
  final _watched = <String, ({Exercise exercise, int rows})>{};
  final _drawing = <String>{};
  final _failed = <String>{};
  Sex? _sex;
  ThumbnailStyle? _style;
  // Pictures from an older body or style arrive after a reset.
  int _generation = 0;
  bool _bodyAsked = false;

  /// A row shows [exercise] in [style]; draws its picture unless it has one.
  void watch(Exercise exercise, ThumbnailStyle style) {
    if (style != _style) {
      _style = style;
      _reset();
    }
    final held = _watched[exercise.id];
    _watched[exercise.id] = (exercise: exercise, rows: (held?.rows ?? 0) + 1);
    if (!_bodyAsked) {
      _bodyAsked = true;
      unawaited(_body.load());
    }
    _pump();
  }

  /// A row stopped showing the exercise [id].
  void unwatch(String id) {
    final held = _watched[id];
    if (held == null) return;
    if (held.rows > 1) {
      _watched[id] = (exercise: held.exercise, rows: held.rows - 1);
    } else {
      _watched.remove(id);
    }
  }

  void _onBody(BodyModelState body) {
    if (body is! BodyModelReady || body.sex == _sex) return;
    _sex = body.sex;
    _reset();
    _pump();
  }

  void _reset() {
    _generation++;
    _failed.clear();
    if (state.images.isNotEmpty) {
      emit(ExerciseThumbnailsState(const {}, state.revision + 1));
    }
  }

  void _pump() {
    final sex = _sex, style = _style;
    if (isClosed || sex == null || style == null) return;
    for (final held in _watched.values.toList()) {
      if (_drawing.length >= _concurrency) return;
      final exercise = held.exercise;
      if (state.images.containsKey(exercise.id) ||
          _drawing.contains(exercise.id) ||
          _failed.contains(exercise.id)) {
        continue;
      }
      unawaited(_draw(exercise, sex, style));
    }
  }

  Future<void> _draw(Exercise exercise, Sex sex, ThumbnailStyle style) async {
    final generation = _generation;
    _drawing.add(exercise.id);
    final result = await _getThumbnail((
      exercise: exercise,
      sex: sex,
      style: style,
    ));
    if (isClosed) return;
    _drawing.remove(exercise.id);
    if (generation == _generation) {
      switch (result) {
        case Ok(:final value):
          emit(
            ExerciseThumbnailsState({
              ...state.images,
              exercise.id: value,
            }, state.revision + 1),
          );
        case Err(:final failure):
          Log.e('thumbnail', 'No thumbnail for ${exercise.id}', failure);
          _failed.add(exercise.id);
      }
    }
    await _pause();
    _pump();
  }

  @override
  Future<void> close() async {
    await _bodyChanges.cancel();
    return super.close();
  }
}
