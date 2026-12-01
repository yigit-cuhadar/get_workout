import 'dart:typed_data';

import 'package:forge_core/forge_core.dart';

import '../../profile/domain/user_profile.dart';
import '../domain/exercise.dart';
import '../domain/exercise_repository.dart';
import '../domain/exercise_thumbnail.dart';
import 'exercise_thumbnail_renderer.dart';
import 'thumbnail_cache.dart';

/// Thumbnails drawn lazily by [ThumbnailRenderer] and kept as files in
/// [ThumbnailCache], under a key of the animation's content hash, the
/// exercise's muscles and the style: a changed recipe, muscle or style, or
/// another body, draws again and replaces the old file.
class ExerciseThumbnailRepositoryImpl implements ExerciseThumbnailRepository {
  const ExerciseThumbnailRepositoryImpl({
    required this.exercises,
    required this.cache,
    required this.renderer,
  });

  final ExerciseRepository exercises;
  final ThumbnailCache cache;
  final ThumbnailRenderer renderer;

  /// The file key for an animation of [contentHash] drawn for [exercise] in
  /// [style]: an FNV-1a hash of all of them, the same on every run.
  static String keyOf(
    String contentHash,
    Exercise exercise,
    ThumbnailStyle style,
  ) {
    final parts = style.parts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final text = [
      contentHash,
      exercise.mainMuscles.map((muscle) => muscle.code).join(','),
      exercise.secondaryMuscles.map((muscle) => muscle.code).join(','),
      style.pixels,
      style.base,
      style.main,
      style.secondary,
      for (final MapEntry(:key, :value) in parts) '$key=$value',
    ].join('|');
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  @override
  Future<Result<Uint8List?>> thumbnail(
    Exercise exercise,
    Sex sex,
    ThumbnailStyle style,
  ) => guard(() async {
    if (exercise.isCustom) return null;
    final animation = switch (await exercises.getStoredAnimation(exercise.id)) {
      Ok(:final value?) => value,
      Ok() => null,
      Err(:final failure) => throw failure,
    };
    if (animation == null) return null;
    final key = keyOf(animation.contentHash, exercise, style);
    final stored = await cache.read(exercise.id, sex, key);
    if (stored != null) return stored;
    final png = await renderer.render(animation, exercise, sex, style);
    await cache.write(exercise.id, sex, key, png);
    return png;
  });
}
