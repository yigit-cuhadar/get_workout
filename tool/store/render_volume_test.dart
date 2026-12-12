// Draws the weekly volume body for the store screenshots: the app's body
// model with each muscle in the heat scale's colour for its sets, as the
// Weekly volume page paints it, on a transparent background and without
// the app's screen around it.
//   RENDER_VOLUME=<out dir> flutter test tool/store/render_volume_test.dart
// Without RENDER_VOLUME the test is skipped, so CI's `flutter test` does not
// draw.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:get_workout/features/exercises/domain/muscle_meshes.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

/// The demo account's week of Dec 7–13 (`tool/seed_demo.dart`), as its
/// Weekly volume page lists it: main sets plus half the assisting ones.
const _sets = {
  Muscle.trap: 17.5,
  Muscle.hamstring: 17.0,
  Muscle.glute: 16.0,
  Muscle.quads: 14.5,
  Muscle.lat: 13.0,
  Muscle.triceps: 11.5,
  Muscle.midDelt: 10.5,
  Muscle.biceps: 10.5,
  Muscle.pec: 10.0,
  Muscle.frontDelt: 10.0,
  Muscle.forearm: 10.0,
  Muscle.calf: 9.0,
  Muscle.rearDelt: 8.5,
  Muscle.erector: 7.0,
  Muscle.adductor: 5.0,
  Muscle.abdominal: 4.0,
};

/// Logical size of the stage; [_ratio] pixels per point.
const _width = 300.0;
const _height = 500.0;
const _ratio = 6.0;

// The app's light palette (forge_preset, app/theme.dart) and
// `muscleHeatColor`'s scale, which reaches heat-high at 20 sets.
const _surface = ui.Color(0xFFFFFFFF);
const _lineStrong = ui.Color(0xFF8B94A3);
const _heatLow = ui.Color(0xFFD3E3DA);
const _heatHigh = ui.Color(0xFF3F7D62);
const _max = 20;

void main() {
  final out = Platform.environment['RENDER_VOLUME'];
  testWidgets(
    'draws the volume body',
    (tester) async {
      late Model3D model;
      await tester.runAsync(() async {
        model = await Model3D.fromGlb(
          File('assets/models/body_male.glb').readAsBytesSync(),
        );
      });
      final colors = {
        for (final MapEntry(key: muscle, value: sets) in _sets.entries)
          for (final mesh in muscle.meshNames)
            mesh: Color.lerp(_heatLow, _heatHigh, (sets / _max).clamp(0, 1))!,
      };
      tester.view
        ..physicalSize = const Size(_width * _ratio, _height * _ratio)
        ..devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      Directory(out!).createSync(recursive: true);
      final shots = {'front': 0.0, 'back': 180.0, 'turned': -25.0};
      for (final MapEntry(key: name, value: yaw) in shots.entries) {
        final key = GlobalKey();
        final camera = ModelViewerController(
          yaw: yaw * math.pi / 180,
          pitch: 0.08,
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: RepaintBoundary(
              key: key,
              child: ModelViewer(
                key: ValueKey(name),
                model: model,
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
