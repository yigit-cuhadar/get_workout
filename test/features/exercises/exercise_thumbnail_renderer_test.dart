import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_motion/forge_motion.dart';
import 'package:get_workout/features/exercises/data/exercise_thumbnail_renderer.dart';
import 'package:get_workout/features/exercises/domain/exercise_animation.dart';
import 'package:get_workout/features/exercises/domain/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';

import 'fixtures.dart';

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

void main() {
  const style = ThumbnailStyle(
    pixels: 156,
    base: 0xFFB9BFC9,
    main: 0xFF2E9E6B,
    secondary: 0xFF9FD8BC,
    parts: {'steel': 0xFF8A93A0, 'floor': 0xFFECEFF3},
  );
  final renderer = MotionThumbnailRenderer(
    loadBody: (sex) async => Model3D.fromGlb(
      File('assets/models/body_${sex.code}.glb').readAsBytesSync(),
    ),
    loadRig: (sex) async =>
        MotionRig.fromJson(_json('assets/models/body_${sex.code}.rig.json')),
  );
  final animation = ExerciseAnimation(
    recipe: _json('content/animations/ex_barbell_back_squat.json'),
    kits: _json('content/animations/_kits.json'),
    contentHash: 'hash',
  );
  final squat = exercise(
    'ex_barbell_back_squat',
    main: [Muscle.quads],
    secondary: [Muscle.glute],
  );

  testWidgets('draws a PNG of the size asked from a real recipe and body', (
    tester,
  ) async {
    final timings = <int>[];
    final pictures = <Sex, List<int>>{};
    await tester.runAsync(() async {
      for (final sex in [Sex.male, Sex.female, Sex.male]) {
        final watch = Stopwatch()..start();
        pictures[sex] = await renderer.render(animation, squat, sex, style);
        timings.add(watch.elapsedMilliseconds);
      }
    });

    final png = pictures[Sex.male]!;
    expect(png.take(4), [0x89, 0x50, 0x4E, 0x47]);
    // IHDR: width and height, big-endian.
    expect(png.sublist(16, 24), [0, 0, 0, 156, 0, 0, 0, 156]);
    expect(pictures[Sex.female], isNot(png));
    // Cost per thumbnail on this machine: the first run warms the solver.
    // ignore: avoid_print
    print('thumbnail ms (male, female, male): $timings');
  });
}
