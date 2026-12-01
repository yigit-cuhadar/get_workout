import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/widgets/muscle_model.dart';
import '../../domain/exercise.dart';
import '../../domain/exercise_thumbnail.dart';
import '../exercise_thumbnail_cubit.dart';

/// A still picture of [exercise]'s movement on the user's body, its main
/// muscles in the strong colour and the others in the lighter one: a
/// [side] square at a row's start. While the picture is drawn the square is
/// empty; an exercise without an animation keeps a dumbbell in it.
class ExerciseThumbnail extends StatefulWidget {
  const ExerciseThumbnail(this.exercise, {super.key});

  final Exercise exercise;

  static const double side = 52;

  @override
  State<ExerciseThumbnail> createState() => _ExerciseThumbnailState();
}

class _ExerciseThumbnailState extends State<ExerciseThumbnail> {
  late final _cubit = context.read<ExerciseThumbnailCubit>();
  ThumbnailStyle? _style;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final style = _styleOf(context);
    if (style == _style) return;
    if (_style != null) _cubit.unwatch(widget.exercise.id);
    _style = style;
    _cubit.watch(widget.exercise, style);
  }

  @override
  void didUpdateWidget(ExerciseThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.exercise.id == oldWidget.exercise.id) return;
    _cubit.unwatch(oldWidget.exercise.id);
    _cubit.watch(widget.exercise, _style!);
  }

  @override
  void dispose() {
    _cubit.unwatch(widget.exercise.id);
    super.dispose();
  }

  static ThumbnailStyle _styleOf(BuildContext context) {
    final p = ForgeStyle.of(context).colors;
    final gw = GwColors.of(context);
    final pixels =
        (ExerciseThumbnail.side * MediaQuery.devicePixelRatioOf(context))
            .round();
    return ThumbnailStyle(
      pixels: pixels,
      base: muscleModelBase(p).toARGB32(),
      main: gw.heatHigh.toARGB32(),
      secondary: gw.muscleSecondary.toARGB32(),
      parts: {
        'gear': p.line.toARGB32(),
        'steel': p.lineStrong.toARGB32(),
        'pad': p.lineStrong.toARGB32(),
        'plate': p.inkMuted.toARGB32(),
        'floor': p.surfaceSunken.toARGB32(),
        'floor_mark': Color.lerp(
          p.surfaceSunken,
          p.lineStrong,
          0.25,
        )!.toARGB32(),
        'shadow': Color.lerp(p.surfaceSunken, p.lineStrong, 0.6)!.toARGB32(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final id = widget.exercise.id;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(style.radii.md),
        child: SizedBox.square(
          dimension: ExerciseThumbnail.side,
          child: ColoredBox(
            color: style.colors.surfaceSunken,
            child:
                BlocSelector<
                  ExerciseThumbnailCubit,
                  ExerciseThumbnailsState,
                  ({bool drawn, Uint8List? png})
                >(
                  selector: (state) => (
                    drawn: state.images.containsKey(id),
                    png: state.images[id],
                  ),
                  builder: (context, picture) {
                    final png = picture.png;
                    if (png != null) {
                      return Image.memory(
                        png,
                        scale: MediaQuery.devicePixelRatioOf(context),
                        gaplessPlayback: true,
                        fit: BoxFit.cover,
                      );
                    }
                    if (!picture.drawn) return const SizedBox.shrink();
                    return Center(
                      child: ForgeIcon(
                        ForgeIcons.fitnessCenter,
                        color: style.colors.inkMuted,
                      ),
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}
