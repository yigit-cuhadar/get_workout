import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_motion/forge_motion.dart';

import '../../profile/domain/user_profile.dart';
import '../domain/exercise.dart';
import '../domain/exercise_animation.dart';
import '../domain/muscle_meshes.dart';
import '../domain/exercise_thumbnail.dart';

/// Draws an exercise's thumbnail.
abstract interface class ThumbnailRenderer {
  /// The PNG of [animation] for [exercise] on [sex]'s body in [style].
  Future<Uint8List> render(
    ExerciseAnimation animation,
    Exercise exercise,
    Sex sex,
    ThumbnailStyle style,
  );
}

/// Solves the recipe with forge_motion on the user's body and draws it at
/// the middle of its loop: the far end of the movement (the bottom of a
/// squat, the top of a pull-up), seen from the recipe's own view.
class MotionThumbnailRenderer implements ThumbnailRenderer {
  const MotionThumbnailRenderer({
    required this.loadBody,
    required this.loadRig,
  });

  final Future<Model3D> Function(Sex sex) loadBody;
  final Future<MotionRig> Function(Sex sex) loadRig;

  static const _ground = {'floor', 'floor_mark', 'shadow'};

  @override
  Future<Uint8List> render(
    ExerciseAnimation animation,
    Exercise exercise,
    Sex sex,
    ThumbnailStyle style,
  ) async {
    final body = await loadBody(sex);
    final motion = Motion(
      rig: await loadRig(sex),
      kits: animation.kits,
      recipe: animation.recipe,
    );
    final gear = motion.gear;
    final model = Model3D.joined([
      body,
      Model3D.fromMesh(
        partNames: gear.partNames,
        positions: gear.positions,
        normals: gear.normals,
        vertexParts: gear.vertexParts,
        indices: gear.indices,
        joints: gear.joints,
      ),
    ]);
    final (yaw, pitch) = motion.view;
    final image = await renderModelStill(
      model,
      width: style.pixels,
      height: style.pixels,
      baseColor: Color(style.base),
      partColors: {
        for (final muscle in exercise.secondaryMuscles)
          for (final mesh in muscle.meshNames) mesh: Color(style.secondary),
        for (final muscle in exercise.mainMuscles)
          for (final mesh in muscle.meshNames) mesh: Color(style.main),
        for (final MapEntry(:key, :value) in style.parts.entries)
          key: Color(value),
      },
      groundParts: _ground,
      motion: _Still(motion),
      time: motion.duration ~/ 2,
      // The viewer turns the model, so a camera at the recipe's yaw is the
      // model turned the other way.
      yaw: -yaw * math.pi / 180,
      pitch: pitch * math.pi / 180,
    );
    try {
      final png = await image.toByteData(format: ImageByteFormat.png);
      return png!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

class _Still implements ModelMotion {
  const _Still(this._motion);

  final Motion _motion;

  @override
  Float64List get bounds => _motion.bounds;

  @override
  Duration get duration => _motion.duration;

  @override
  int get jointCount => _motion.jointCount;

  @override
  int get markerCount => 0;

  @override
  void sample(Duration time, Float32List out) => _motion.sample(time, out);

  @override
  void sampleMarkers(Duration time, Float32List out) {}
}
