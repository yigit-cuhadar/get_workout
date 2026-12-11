import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/exercise.dart';
import '../exercise_motion_cubit.dart';
import 'exercise_motion_view.dart';
import 'exercise_thumbnail.dart';

/// [exercise]'s animation playing in all the room it is given, as the
/// exercise page shows it but not to be turned: for a stage. While the
/// animation loads, and when it cannot play, its still picture stands in
/// its place. [overlay] draws over a playing animation, under its cubit.
class ExerciseStageMotion extends StatelessWidget {
  const ExerciseStageMotion(this.exercise, {super.key, this.overlay});

  final Exercise exercise;
  final Widget Function(MotionReady motion)? overlay;

  /// The still picture's share of the room's shorter side.
  static const double _picture = 0.7;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ExerciseMotionCubit>(param1: exercise.id)..load(),
    child: LayoutBuilder(
      builder: (context, constraints) =>
          switch (context.watch<ExerciseMotionCubit>().state) {
            final MotionReady motion => Stack(
              children: [
                Positioned.fill(
                  child: ExerciseMotionView(
                    motion: motion,
                    main: exercise.mainMuscles,
                    secondary: exercise.secondaryMuscles,
                    height: constraints.maxHeight,
                    interactive: false,
                  ),
                ),
                ?overlay?.call(motion),
              ],
            ),
            _ => Center(
              child: ExerciseThumbnail(
                exercise,
                side:
                    math.min(constraints.maxWidth, constraints.maxHeight) *
                    _picture,
              ),
            ),
          },
    ),
  );
}
