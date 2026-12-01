import 'dart:typed_data';

import 'package:forge_core/forge_core.dart';

import '../../profile/domain/user_profile.dart';
import 'exercise.dart';

/// How a thumbnail is drawn: its side in pixels and the colours (ARGB) of
/// the body, the muscles it works and the gear and floor parts by name. The
/// presentation fills it from the theme, so a change of theme draws again.
class ThumbnailStyle extends Equatable {
  const ThumbnailStyle({
    required this.pixels,
    required this.base,
    required this.main,
    required this.secondary,
    required this.parts,
  });

  final int pixels;
  final int base;
  final int main;
  final int secondary;

  /// Colour per gear or floor part name.
  final Map<String, int> parts;

  @override
  List<Object?> get props => [pixels, base, main, secondary, parts];
}

/// A still picture of an exercise's movement, drawn once from its animation
/// and kept on the phone.
abstract interface class ExerciseThumbnailRepository {
  /// The PNG of [exercise] on [sex]'s body in [style], or null when the
  /// exercise has no animation (a custom one never has).
  Future<Result<Uint8List?>> thumbnail(
    Exercise exercise,
    Sex sex,
    ThumbnailStyle style,
  );
}
