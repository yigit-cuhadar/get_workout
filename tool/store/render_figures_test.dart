// Draws the store figures that are not a mistake or the volume body: the
// exercise lineup of the product page header and search image, the programs
// shot's figures and the body with the chest picked for the Exercises shot. The app's own
// ModelViewer in the app's colours, on a transparent background, trimmed to
// the figure.
//   RENDER_FIGURES=tool/store/figures flutter test tool/store/render_figures_test.dart
// Without RENDER_FIGURES the test is skipped, so CI's `flutter test` does not
// draw.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_motion/forge_motion.dart';
import 'package:get_workout/features/exercises/domain/muscle_meshes.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

/// Exercise figure: file name → (exercise, point in the loop, degrees added
/// to the recipe's own view, camera zoom). The lineup stands in the product
/// page header and search image; the program figures in the programs shot.
const _exercises = {
  'lineup_overhead_press': ('ex_overhead_press', 0.5, 0.0, 1.35),
  'lineup_band_lateral_raise': ('ex_band_lateral_raise', 0.5, 0.0, 1.35),
  'lineup_back_squat': ('ex_barbell_back_squat', 0.5, 30.0, 1.35),
  'lineup_deadlift': ('ex_barbell_deadlift', 0.5, 30.0, 1.35),
  'program_goblet_squat': ('ex_goblet_squat', 0.5, 30.0, 0.95),
  'program_push_up': ('ex_push_up', 0.3, 30.0, 0.95),
};

// The app's light palette (forge_preset, app/theme.dart).
const _surface = ui.Color(0xFFFFFFFF);
const _lineStrong = ui.Color(0xFF8B94A3);
const _line = ui.Color(0xFFDCE0E7);
const _inkMuted = ui.Color(0xFF586273);
const _main = ui.Color(0xFF3F7D62);
const _secondary = ui.Color(0xFF8FB3A0);
const _ground = {'floor', 'floor_mark', 'shadow'};

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

List<Muscle> _muscles(Object? codes) => [
  for (final code in codes! as List<Object?>) ?Muscle.values.byCode(code),
];

void main() {
  final out = Platform.environment['RENDER_FIGURES'];
  testWidgets(
    'draws the store figures',
    (tester) async {
      Directory(out!).createSync(recursive: true);
      addTearDown(tester.view.reset);
      final exercises = [
        for (final file in Directory('content/exercises').listSync())
          if (file.path.endsWith('.json'))
            ...(jsonDecode(File(file.path).readAsStringSync()) as List<Object?>)
                .cast<Map<String, Object?>>(),
      ];
      late Model3D body;
      await tester.runAsync(() async {
        body = await Model3D.fromGlb(
          File('assets/models/body_male.glb').readAsBytesSync(),
        );
      });

      tester.view
        ..physicalSize = const Size(400 * 6, 400 * 6)
        ..devicePixelRatio = 6;
      for (final MapEntry(key: name, value: (id, t, turn, zoom))
          in _exercises.entries) {
        final exercise = exercises.firstWhere((e) => e['id'] == id);
        late Model3D model;
        late Motion motion;
        await tester.runAsync(() async {
          motion = Motion(
            rig: MotionRig.fromJson(_json('assets/models/body_male.rig.json')),
            kits: _json('content/animations/_kits.json'),
            recipe: _json('content/animations/$id.json'),
          );
          model = Model3D.joined([body, _gear(motion.gear)]);
        });
        final (yaw, pitch) = motion.view;
        await _shoot(
          tester,
          '$out/$name.png',
          model,
          _From(motion, motion.duration * t),
          {
            for (final muscle in _muscles(exercise['secondaryMuscles']))
              for (final mesh in muscle.meshNames) mesh: _secondary,
            for (final muscle in _muscles(exercise['mainMuscles']))
              for (final mesh in muscle.meshNames) mesh: _main,
            'gear': _line,
            'steel': _lineStrong,
            'pad': _lineStrong,
            'plate': _inkMuted,
            'band': _main,
          },
          ModelViewerController(
            yaw: -(yaw + turn) * math.pi / 180,
            pitch: pitch * math.pi / 180,
            zoom: zoom,
          ),
        );
      }

      // Turned a little, as the Exercises tab's body is when it is dragged.
      tester.view
        ..physicalSize = const Size(300 * 8, 500 * 8)
        ..devicePixelRatio = 8;
      await _shoot(tester, '$out/body_chest.png', body, null, {
        for (final mesh in Muscle.pec.meshNames) mesh: _main,
      }, ModelViewerController(yaw: -0.55, pitch: 0.08, zoom: 1.9));
    },
    skip: out == null,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

/// The recipe's gear without the floor, its marks and the shadow: the
/// store's stage is the floor.
Model3D _gear(MotionMesh gear) {
  final indices = <int>[];
  for (var i = 0; i < gear.indices.length; i += 3) {
    final part = gear.partNames[gear.vertexParts[gear.indices[i]]];
    if (!_ground.contains(part)) indices.addAll(gear.indices.sublist(i, i + 3));
  }
  if (indices.isEmpty) indices.addAll([0, 0, 0]);
  return Model3D.fromMesh(
    partNames: gear.partNames,
    positions: gear.positions,
    normals: gear.normals,
    vertexParts: gear.vertexParts,
    indices: Uint16List.fromList(indices),
    joints: gear.joints,
  );
}

Future<void> _shoot(
  WidgetTester tester,
  String path,
  Model3D model,
  ModelMotion? motion,
  Map<String, Color> colors,
  ModelViewerController camera,
) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: ModelViewer(
          key: ValueKey(path),
          model: model,
          motion: motion,
          playing: false,
          interactive: false,
          controller: camera,
          baseColor: Color.lerp(_surface, _lineStrong, 0.45),
          partColors: colors,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    final trimmed = await _trim(image);
    final png = await trimmed.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    trimmed.dispose();
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  });
  camera.dispose();
}

/// [image] cut to the pixels that are not (almost) transparent.
Future<ui.Image> _trim(ui.Image image) async {
  final rgba = (await image.toByteData())!;
  var (left, top, right, bottom) = (image.width, image.height, 0, 0);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (rgba.getUint8((y * image.width + x) * 4 + 3) > 8) {
        left = math.min(left, x);
        right = math.max(right, x + 1);
        top = math.min(top, y);
        bottom = math.max(bottom, y + 1);
      }
    }
  }
  final recorder = ui.PictureRecorder();
  final src = Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right.toDouble(),
    bottom.toDouble(),
  );
  Canvas(recorder).drawImageRect(image, src, Offset.zero & src.size, Paint());
  return recorder.endRecording().toImage(right - left, bottom - top);
}

/// [motion] starting [from] into its loop, so a held first frame is that
/// moment.
class _From implements ModelMotion {
  _From(this.motion, this.from);

  final Motion motion;
  final Duration from;

  @override
  Float64List get bounds => motion.bounds;

  @override
  Duration get duration => motion.duration;

  @override
  int get jointCount => motion.jointCount;

  @override
  int get markerCount => motion.markerCount;

  @override
  void sample(Duration time, Float32List out) =>
      motion.sample(time + from, out);

  @override
  void sampleMarkers(Duration time, Float32List out) =>
      motion.sampleMarkers(time + from, out);
}
