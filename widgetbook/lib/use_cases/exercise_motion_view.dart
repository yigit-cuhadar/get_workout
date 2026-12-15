import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_motion/forge_motion.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/exercises/domain/exercise_animation.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/exercises/presentation/exercise_motion_cubit.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_motion_view.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_stage.dart';
import 'package:get_workout/features/exercises/presentation/widgets/playing_mistake.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

// The barbell bench press's recipe and the two kits it uses, as
// content/animations holds them.
const _recipe =
    r'{"status":"approved","view":[50,14],"poses":{"top":{"pelvis":[0,0.05,0.57],"pelvis_rot":[-82,0,0],"lumbar":-6,"chest":-10,"neck":-8,"foot":{"at":[0.3,-0.4],"floor":0,"yaw":25},"hand":{"pos":[0.36,0.47,1.083],"fingers":[0.0,0.391,0.921],"palm":[0.0,-0.921,0.391],"curl":75},"elbow":[1,-0.9,-0.3],"clavicle":[0,-12]},"bottom":{"extends":"top","hand":{"pos":[0.36,0.4,0.772],"fingers":[0.0,0.612,0.791],"palm":[0.0,-0.791,0.612]}}},"keys":[[0,"top"],[1.5,"bottom"],[1.7,"bottom"],[2.6,"top"],[3.1,"top"]],"gear":[{"kit":"barbell"},{"kit":"flat_bench","at":[0,0.35,0]}],"mistakes":[{"line":0,"status":"approved","ring":["chest"],"poses":{"rebound":{"extends":"bottom","hand":{"pos":[0.36,0.415,0.86]}}},"keys":[[0,"top"],[0.6,"bottom"],[0.72,"rebound"],[1.5,"top"],[2.0,"top"]]},{"line":1,"status":"approved","ring":["elbow_L","elbow_R"],"poses":{"bottom":{"elbow":[1,0.05,-0.2],"hand":{"pos":[0.36,0.45,0.749],"fingers":[0.0,0.271,0.963],"palm":[0.0,-0.963,0.271]}}}},{"line":2,"status":"approved","ring":["hip_L","hip_R"],"poses":{"drive":{"extends":"bottom","pelvis":[0,0.07,0.678],"pelvis_rot":[-110,0,0],"lumbar":4,"chest":8,"hand":{"pos":[0.36,0.435,0.95]}}},"keys":[[0,"top"],[1.5,"bottom"],[1.7,"bottom"],[2.1,"drive"],[2.6,"top"],[3.1,"top"]]}]}';
const _kits =
    r'{"barbell":{"status":"approved","values":{"plate":0.225},"pieces":[{"cyl":[{"grips":[-1.1,0,0]},{"grips":[1.1,0,0]}],"r":0.014,"colour":"steel"},{"cyl":[{"grips":[-0.62,0,0]},{"grips":[-0.66,0,0]}],"r":0.04,"colour":"steel"},{"cyl":[{"grips":[-0.66,0,0]},{"grips":[-1.1,0,0]}],"r":0.025,"colour":"steel"},{"cyl":[{"grips":[-0.66,0,0]},{"grips":[-0.7,0,0]}],"r":"$plate","colour":"plate"},{"cyl":[{"grips":[-0.7,0,0]},{"grips":[-0.735,0,0]}],"r":0.17,"colour":"plate"},{"cyl":[{"grips":[0.62,0,0]},{"grips":[0.66,0,0]}],"r":0.04,"colour":"steel"},{"cyl":[{"grips":[0.66,0,0]},{"grips":[1.1,0,0]}],"r":0.025,"colour":"steel"},{"cyl":[{"grips":[0.66,0,0]},{"grips":[0.7,0,0]}],"r":"$plate","colour":"plate"},{"cyl":[{"grips":[0.7,0,0]},{"grips":[0.735,0,0]}],"r":0.17,"colour":"plate"}]},"flat_bench":{"status":"approved","pieces":[{"box":[0,0,0.385],"size":[0.28,1.2,0.07],"colour":"pad"},{"box":[0,0,0.32],"size":[0.06,1.0,0.06]},{"box":[0,-0.42,0.17],"size":[0.06,0.06,0.3]},{"box":[0,0.42,0.17],"size":[0.06,0.06,0.3]},{"box":[0,-0.42,0.02],"size":[0.44,0.06,0.04]},{"box":[0,0.42,0.02],"size":[0.44,0.06,0.04]}]}}';

const _main = [Muscle.pec];
const _secondary = [Muscle.frontDelt, Muscle.triceps];

const _mistakes = [
  'Bouncing the bar off the chest.',
  'Flaring the elbows straight out to the sides.',
  'Lifting the hips off the bench.',
];

final Future<(Model3D, MotionRig)> _body = () async {
  final glb = await rootBundle.load(
    'packages/get_workout/assets/models/body_male.glb',
  );
  final rig = await rootBundle.loadString(
    'packages/get_workout/assets/models/body_male.rig.json',
  );
  return (
    await Model3D.fromGlb(glb.buffer.asUint8List()),
    MotionRig.fromJson(jsonDecode(rig) as Map<String, Object?>),
  );
}();

final _motions = <int, Future<MotionReady>>{};

/// Clip [selected] of the bench press solved on the male body, as
/// ExerciseMotionCubit solves it; once per clip.
Future<MotionReady> _motion(int selected) =>
    _motions[selected] ??= _solve(selected);

Future<MotionReady> _solve(int selected) async {
  final (body, rig) = await _body;
  final animation = ExerciseAnimation(
    recipe: jsonDecode(_recipe) as Map<String, Object?>,
    kits: jsonDecode(_kits) as Map<String, Object?>,
  );
  final clips = animation.clips;
  final motion = Motion(
    rig: rig,
    kits: animation.kits,
    recipe: animation.recipe,
    mistake: clips[selected].mistake,
  );
  final gear = motion.gear;
  return MotionReady(
    clips: clips,
    selected: selected,
    model: Model3D.joined([
      body,
      Model3D.fromMesh(
        partNames: gear.partNames,
        positions: gear.positions,
        normals: gear.normals,
        vertexParts: gear.vertexParts,
        indices: gear.indices,
        joints: gear.joints,
      ),
    ]),
    motion: ClipMotion(motion),
  );
}

/// [builder] once clip [selected] is solved, at the stage's height.
Widget _solved(int selected, Widget Function(MotionReady motion) builder) =>
    SizedBox(
      height: ExerciseStage.height,
      child: FutureBuilder(
        future: _motion(selected),
        builder: (context, snapshot) => switch (snapshot.data) {
          final motion? => builder(motion),
          null => const SizedBox.shrink(),
        },
      ),
    );

Widget _view(BuildContext context, int selected, {bool interactive = true}) =>
    ColoredBox(
      color: ForgeStyle.of(context).colors.surface,
      child: _solved(
        selected,
        (motion) => ExerciseMotionView(
          motion: motion,
          main: _main,
          secondary: _secondary,
          height: ExerciseStage.height,
          interactive: interactive,
        ),
      ),
    );

@widgetbook.UseCase(name: 'Playing', type: ExerciseMotionView)
Widget motionPlaying(BuildContext context) => _view(context, 0);

@widgetbook.UseCase(name: 'A mistake', type: ExerciseMotionView)
Widget motionMistake(BuildContext context) => _view(context, 1);

@widgetbook.UseCase(name: 'Not interactive', type: ExerciseMotionView)
Widget motionStill(BuildContext context) =>
    _view(context, 0, interactive: false);

/// The stage as the exercise page shows a playing clip: Movement and
/// Muscles in its corner and, for a mistake, the mistake's strip.
Widget _stage(int selected) => ListView(
  children: [
    ExerciseStage(
      main: _main,
      secondary: _secondary,
      overlays: [
        PositionedDirectional(
          top: Gap.sm,
          start: Gap.md,
          width: 200,
          child: ForgeSegmentedControl<bool>(
            segments: const [
              ForgeSegment(value: true, label: 'Movement'),
              ForgeSegment(value: false, label: 'Muscles'),
            ],
            selected: true,
            onChanged: (_) {},
          ),
        ),
        if (selected != 0)
          Positioned(
            left: Gap.sm,
            right: Gap.sm,
            bottom: Gap.sm,
            child: PlayingMistake(
              number: selected,
              text: _mistakes[selected - 1],
              onClose: () {},
            ),
          ),
      ],
      child: _solved(
        selected,
        (motion) => ExerciseMotionView(
          motion: motion,
          main: _main,
          secondary: _secondary,
          height: ExerciseStage.height,
        ),
      ),
    ),
  ],
);

@widgetbook.UseCase(name: 'Movement', type: ExerciseStage)
Widget exerciseStageMovement(BuildContext context) => _stage(0);

@widgetbook.UseCase(name: 'Movement, a mistake playing', type: ExerciseStage)
Widget exerciseStageMistake(BuildContext context) => _stage(1);

Widget _strip(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.all(Gap.sm),
  child: PlayingMistake(
    number: context.knobs.int.slider(
      label: 'Number',
      initialValue: 1,
      min: 1,
      max: 9,
    ),
    text: context.knobs.string(label: 'Line', initialValue: text),
    onClose: () {},
  ),
);

@widgetbook.UseCase(name: 'One line', type: PlayingMistake)
Widget playingMistake(BuildContext context) => _strip(context, _mistakes[0]);

@widgetbook.UseCase(name: 'Two lines at most', type: PlayingMistake)
Widget playingMistakeLong(BuildContext context) => _strip(
  context,
  'Letting the lower back arch off the bench while the hips lift and the '
  'bar drifts toward the neck on the way up.',
);
