import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../profile/domain/user_profile.dart';
import '../../../profile/presentation/profile_cubit.dart';
import '../../domain/exercise.dart';

/// A still picture of [exercise]'s movement on the profile's body, its main
/// muscles in green: a [side] square, by default at a row's start. The pictures are
/// bundled (`assets/exercise_thumbnails`, drawn by
/// `tool/thumbnails/render_thumbnails_test.dart`); an exercise without one
/// (a custom one, or one approved after the last release) keeps a dumbbell.
/// The square is empty while the picture decodes.
class ExerciseThumbnail extends StatelessWidget {
  const ExerciseThumbnail(this.exercise, {super.key, this.side = rowSide});

  final Exercise exercise;
  final double side;

  /// At a row's start.
  static const double rowSide = 52;

  /// The bundled file of exercise [id] on [sex]'s body.
  static String asset(String id, Sex sex) =>
      'assets/exercise_thumbnails/$id.${sex.code}.png';

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final sex = context.select(
      (ProfileCubit cubit) => cubit.state.profile.sex ?? Sex.male,
    );
    final pixels = (side * MediaQuery.devicePixelRatioOf(context)).round();
    final dumbbell = Center(
      child: ForgeIcon(ForgeIcons.fitnessCenter, color: style.colors.inkMuted),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(style.radii.md),
        child: SizedBox.square(
          dimension: side,
          child: ColoredBox(
            color: style.colors.surfaceSunken,
            child: exercise.isCustom
                ? dumbbell
                : Image.asset(
                    asset(exercise.id, sex),
                    cacheWidth: pixels,
                    cacheHeight: pixels,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => dumbbell,
                  ),
          ),
        ),
      ),
    );
  }
}
