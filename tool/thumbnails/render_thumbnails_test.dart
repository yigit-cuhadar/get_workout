// Draws the exercise list thumbnails: every approved recipe of
// content/animations on both bodies into assets/exercise_thumbnails.
//   RENDER_THUMBNAILS=1 flutter test tool/thumbnails/render_thumbnails_test.dart
// Without RENDER_THUMBNAILS the test is skipped, so CI's `flutter test` does
// not draw. Run it again after a recipe, kit or body changes, then commit
// the files.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_motion/forge_motion.dart';
import 'package:get_workout/features/exercises/domain/muscle_meshes.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:image/image.dart' as img;

/// 52 pt at 3x.
const _pixels = 156;

// Mid tones that read on the light and the dark surface.
const _base = ui.Color(0xFF9099A8);
const _main = ui.Color(0xFF3F9E73);
const _secondary = ui.Color(0xFF86BFA3);
const _parts = {
  'gear': ui.Color(0xFFB4BBC6),
  'steel': ui.Color(0xFF7A8494),
  'pad': ui.Color(0xFF7A8494),
  'plate': ui.Color(0xFF5E6877),
};
const _ground = {'floor', 'floor_mark', 'shadow'};

// Kits left out of a still, and out of its framing: a wall the ball
// rebounds off would shrink the body to a third of the square.
const _leftOut = {
  'ex_medicine_ball_chest_pass': {'wall'},
  'ex_medicine_ball_rotational_throw': {'wall'},
};

// A clip of these poses, one second apart, instead of the recipe's keys,
// for an exercise whose loop throws the ball far: its framing then holds
// the body, and the still (the middle) is the ball still in the hands.
const _keys = {
  'ex_medicine_ball_chest_pass': ['set', 'b1', 'set'],
};

// Where in the loop (0 to 1) the still is taken, for an exercise whose
// middle frame is a poor still (the ball in the air, a floor pick-up).
const _stillAt = {
  'ex_medicine_ball_chest_pass': 0.25,
  'ex_medicine_ball_slam': 0.67,
  'ex_wall_ball': 0.317,
};

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

void main() {
  testWidgets(
    'draws the thumbnails',
    (tester) async {
      final kits = _json('content/animations/_kits.json');
      final muscles = <String, Map<String, Object?>>{
        for (final file in Directory('content/exercises').listSync())
          if (file.path.endsWith('.json'))
            for (final e in jsonDecode(
              File(file.path).readAsStringSync(),
            ) as List<Object?>)
              (e! as Map<String, Object?>)['id']! as String:
                  e as Map<String, Object?>,
      };
      final out = Directory('assets/exercise_thumbnails')
        ..createSync(recursive: true);
      for (final old in out.listSync()) {
        old.deleteSync();
      }
      final failed = <String>[];
      await tester.runAsync(() async {
        for (final sex in ['male', 'female']) {
          final body = await Model3D.fromGlb(
            File('assets/models/body_$sex.glb').readAsBytesSync(),
          );
          final rig = MotionRig.fromJson(
            _json('assets/models/body_$sex.rig.json'),
          );
          final recipes =
              Directory('content/animations')
                  .listSync()
                  .whereType<File>()
                  .where((f) => f.uri.pathSegments.last.startsWith('ex_'))
                  .toList()
                ..sort((a, b) => a.path.compareTo(b.path));
          for (final file in recipes) {
            final recipe = _json(file.path);
            if (recipe['status'] != 'approved') continue;
            final id = file.uri.pathSegments.last.replaceFirst('.json', '');
            final exercise = muscles[id]!;
            try {
              final png = await _draw(body, rig, kits, id, recipe, exercise);
              File('${out.path}/$id.$sex.png').writeAsBytesSync(png);
            } on Object catch (error) {
              failed.add('$id.$sex: $error');
            }
          }
        }
      });
      expect(failed, isEmpty);
    },
    skip: Platform.environment['RENDER_THUMBNAILS'] == null,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

List<Muscle> _muscles(Object? codes) => [
  for (final code in codes! as List<Object?>) ?Muscle.values.byCode(code),
];

Future<List<int>> _draw(
  Model3D body,
  MotionRig rig,
  Map<String, Object?> kits,
  String id,
  Map<String, Object?> recipe,
  Map<String, Object?> exercise,
) async {
  final leftOut = _leftOut[id] ?? const <String>{};
  final keys = _keys[id];
  final motion = Motion(
    rig: rig,
    kits: kits,
    recipe: {
      ...recipe,
      if (leftOut.isNotEmpty)
        'gear': [
          for (final gear in recipe['gear']! as List<Object?>)
            if (!leftOut.contains((gear! as Map<String, Object?>)['kit'])) gear,
        ],
      if (keys != null)
        'keys': [
          for (var i = 0; i < keys.length; i++) [i.toDouble(), keys[i]],
        ],
    },
  );
  final gear = motion.gear;
  // The floor, its marks and the shadow are left out (their triangles
  // dropped): the square's own colour is the floor.
  final indices = <int>[];
  for (var i = 0; i < gear.indices.length; i += 3) {
    if (!_ground.contains(gear.partNames[gear.vertexParts[gear.indices[i]]])) {
      indices.addAll(gear.indices.sublist(i, i + 3));
    }
  }
  // The joints of the floor and shadow stay, so the model keeps the
  // motion's joint count; a gear mesh with no triangle left gets one
  // degenerate one.
  if (indices.isEmpty) indices.addAll([0, 0, 0]);
  final model = Model3D.joined([
    body,
    Model3D.fromMesh(
      partNames: gear.partNames,
      positions: gear.positions,
      normals: gear.normals,
      vertexParts: gear.vertexParts,
      indices: Uint16List.fromList(indices),
      joints: gear.joints,
    ),
  ]);
  final (yaw, pitch) = motion.view;
  final image = await renderModelStill(
    model,
    width: _pixels,
    height: _pixels,
    baseColor: _base,
    partColors: {
      for (final muscle in _muscles(exercise['secondaryMuscles']))
        for (final mesh in muscle.meshNames) mesh: _secondary,
      for (final muscle in _muscles(exercise['mainMuscles']))
        for (final mesh in muscle.meshNames) mesh: _main,
      ..._parts,
    },
    groundParts: _ground,
    motion: _Still(motion),
    // The far end of the movement, the middle of the loop, unless _stillAt
    // says otherwise.
    time: motion.duration * (_stillAt[id] ?? 0.5),
    // The viewer turns the model, so a camera at the recipe's yaw is the
    // model turned the other way.
    yaw: -yaw * math.pi / 180,
    pitch: pitch * math.pi / 180,
  );
  final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  final decoded = img.Image.fromBytes(
    width: _pixels,
    height: _pixels,
    bytes: raw!.buffer,
    numChannels: 4,
  );
  return _indexed(decoded);
}

/// 63 colours and a transparent one: the shading survives and the file is a
/// third of the size. Edge pixels are opaque or not, which at 3x is not seen.
List<int> _indexed(img.Image rgba) {
  final colors = img.quantize(
    rgba,
    numberOfColors: 63,
    method: img.QuantizeMethod.octree,
    dither: img.DitherKernel.none,
  );
  final palette = img.PaletteUint8(64, 4)..setRgba(0, 0, 0, 0, 0);
  for (var i = 0; i < 63; i++) {
    final c = colors.palette!;
    palette.setRgba(i + 1, c.getRed(i), c.getGreen(i), c.getBlue(i), 255);
  }
  final out = img.Image(
    width: rgba.width,
    height: rgba.height,
    numChannels: 1,
    palette: palette,
  );
  for (final p in out) {
    final x = p.x, y = p.y;
    p.index = rgba.getPixel(x, y).a < 128
        ? 0
        : colors.getPixel(x, y).index.toInt() + 1;
  }
  return img.encodePng(out, level: 9);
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
