// Draws one exercise mistake for the store screenshots: the app's own
// ModelViewer, with the app's colours and rings, on a transparent background
// and without the app's screen around it.
//   RENDER_MISTAKE=<out dir> flutter test tool/store/render_mistake_test.dart
// Without RENDER_MISTAKE the test is skipped, so CI's `flutter test` does not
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

const _exercise = 'ex_barbell_bench_press';

/// Index into the recipe's `mistakes`: the elbows flared to the sides.
const _mistake = 1;

/// Logical size of the stage; [_ratio] pixels per point.
const _side = 400.0;
const _ratio = 6.0;

// The app's light palette (forge_preset, app/theme.dart).
const _surface = ui.Color(0xFFFFFFFF);
const _lineStrong = ui.Color(0xFF8B94A3);
const _line = ui.Color(0xFFDCE0E7);
const _inkMuted = ui.Color(0xFF586273);
const _danger = ui.Color(0xFFA6473C);
const _main = ui.Color(0xFF3F7D62);
const _secondary = ui.Color(0xFF8FB3A0);
const _ground = {'floor', 'floor_mark', 'shadow'};

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

List<Muscle> _muscles(Object? codes) => [
  for (final code in codes! as List<Object?>) ?Muscle.values.byCode(code),
];

void main() {
  final out = Platform.environment['RENDER_MISTAKE'];
  testWidgets(
    'draws the mistake',
    (tester) async {
      final exercise = [
        for (final file in Directory('content/exercises').listSync())
          if (file.path.endsWith('.json'))
            ...(jsonDecode(File(file.path).readAsStringSync()) as List<Object?>)
                .cast<Map<String, Object?>>(),
      ].firstWhere((e) => e['id'] == _exercise);
      late Model3D model;
      late Motion motion;
      await tester.runAsync(() async {
        final body = await Model3D.fromGlb(
          File('assets/models/body_male.glb').readAsBytesSync(),
        );
        motion = Motion(
          rig: MotionRig.fromJson(_json('assets/models/body_male.rig.json')),
          kits: _json('content/animations/_kits.json'),
          recipe: _json('content/animations/$_exercise.json'),
          mistake: _mistake,
        );
        final gear = motion.gear;
        // The floor, its marks and the shadow are dropped: the store's
        // stage is the floor.
        final indices = <int>[];
        for (var i = 0; i < gear.indices.length; i += 3) {
          final part = gear.partNames[gear.vertexParts[gear.indices[i]]];
          if (!_ground.contains(part)) {
            indices.addAll(gear.indices.sublist(i, i + 3));
          }
        }
        if (indices.isEmpty) indices.addAll([0, 0, 0]);
        model = Model3D.joined([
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
      });
      final colors = {
        for (final muscle in _muscles(exercise['secondaryMuscles']))
          for (final mesh in muscle.meshNames) mesh: _secondary,
        for (final muscle in _muscles(exercise['mainMuscles']))
          for (final mesh in muscle.meshNames) mesh: _main,
        'gear': _line,
        'steel': _lineStrong,
        'pad': _lineStrong,
        'plate': _inkMuted,
      };
      final (yaw0, pitch) = motion.view;
      final shots = <String, (double, double, double)>{
        for (final t in [0.4, 0.5, 0.6])
          for (final yaw in [yaw0, yaw0 - 25, yaw0 + 25])
            't${(t * 100).round()}_y${yaw.round()}': (t, yaw, pitch),
      };
      tester.view
        ..physicalSize = const Size(_side * _ratio, _side * _ratio)
        ..devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      Directory(out!).createSync(recursive: true);
      for (final MapEntry(key: name, value: (t, yaw, pitch)) in shots.entries) {
        final key = GlobalKey();
        final camera = ModelViewerController(
          yaw: -yaw * math.pi / 180,
          pitch: pitch * math.pi / 180,
          zoom: 1.35,
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: ModelViewer(
                key: ValueKey(name),
                model: model,
                motion: _From(motion, motion.duration * t),
                playing: false,
                interactive: false,
                controller: camera,
                baseColor: Color.lerp(_surface, _lineStrong, 0.45),
                partColors: colors,
                markerColor: _danger,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: _ratio);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
        camera.dispose();
      }
    },
    skip: out == null,
    timeout: const Timeout(Duration(minutes: 10)),
  );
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
