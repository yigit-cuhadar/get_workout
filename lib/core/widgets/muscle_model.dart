import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../features/exercises/domain/muscle_meshes.dart';
import '../../features/exercises/domain/vocabulary.dart';
import '../../features/exercises/presentation/vocabulary_labels.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// The body's colour where no muscle colour is given. On a dark surface it is
/// halfway to the ink, so the lit model reads as a light grey sculpture
/// (owner's pick D1 A, 2026-11-20).
Color muscleModelBase(ForgePalette p) => p.surface.computeLuminance() < 0.5
    ? Color.lerp(p.surface, p.ink, 0.55)!
    : Color.lerp(p.surface, p.lineStrong, 0.45)!;

/// Every mesh of each muscle in [colors] in that muscle's colour.
Map<String, Color> muscleMeshColors(Map<Muscle, Color> colors) => {
  for (final MapEntry(key: muscle, value: color) in colors.entries)
    for (final mesh in muscle.meshNames) mesh: color,
};

/// The one rotatable body model where muscles are explored (Exercises,
/// Weekly volume), in a framed panel with Front / Back in its corner. A
/// tap on a muscle, or a slide across muscles and its release, opens it
/// through [onOpen]; while sliding, the muscle under the finger shows in
/// a bar at the bottom; without [onOpen] it only turns. Muscles in
/// [colors] are painted so. With [sides] Front / Back sit in the corner. A
/// [footer] (Weekly volume's hint and legend) sits under the model inside
/// the panel.
class MuscleModel extends StatefulWidget {
  const MuscleModel({
    super.key,
    required Model3D this.model,
    this.onOpen,
    required String this.semanticLabel,
    this.colors = const {},
    this.sides = true,
    this.footer,
    this.frame,
  }) : onRetry = null,
       message = null;

  /// The model loads: a shimmering figure, over a shimmering [footer].
  const MuscleModel.loading({super.key, this.sides = true, this.footer})
    : model = null,
      onOpen = null,
      semanticLabel = null,
      colors = const {},
      onRetry = null,
      frame = null,
      message = null;

  /// The model could not load: the error, [message] on what still works,
  /// and Retry.
  const MuscleModel.failed({
    super.key,
    required String this.message,
    required VoidCallback this.onRetry,
  }) : sides = false,
       footer = null,
       frame = null,
       model = null,
       onOpen = null,
       semanticLabel = null,
       colors = const {};

  final Model3D? model;
  final ValueChanged<Muscle>? onOpen;
  final String? semanticLabel;
  final String? message;
  final Map<Muscle, Color> colors;
  final VoidCallback? onRetry;
  final bool sides;
  final Widget? footer;

  /// Wraps the viewer alone, the Front / Back control and [footer] staying
  /// as they are (the Premium lock over the model).
  final Widget Function(Widget viewer)? frame;

  @override
  State<MuscleModel> createState() => _MuscleModelState();
}

class _MuscleModelState extends State<MuscleModel> {
  final _camera = ModelViewerController();

  /// The muscle under the finger while sliding.
  Muscle? _scrubbed;

  static const double _minSegmentsWidth = 120;

  /// The Front / Back control's width: [_minSegmentsWidth], or wider when a
  /// language's labels need it. Each segment pads its label by [Gap.sm] a
  /// side; ForgeSegmentedControl's track adds 3 a side and 2 between.
  double _segmentsWidth(BuildContext context, List<String> labels) {
    final style = Theme.of(context).textTheme.bodySmall!
        .copyWith(fontWeight: FontWeight.w600);
    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return math
        .max(_minSegmentsWidth, 2 * (widest + 2 * Gap.sm) + 8)
        .ceilToDouble();
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onScrub(String? part) {
    final muscle = part == null ? null : muscleOfMesh(part);
    if (muscle == _scrubbed) return;
    if (muscle != null) HapticFeedback.selectionClick();
    setState(() => _scrubbed = muscle);
  }

  void _onScrubEnd(String? part) {
    // The viewer also ends a slide when it is disposed.
    if (!mounted) return;
    setState(() => _scrubbed = null);
    // An interrupted slide reports no part and opens nothing.
    if (part != null) _open(part);
  }

  void _open(String part) {
    if (muscleOfMesh(part) case final muscle?) widget.onOpen!(muscle);
  }

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final p = style.colors;
    final l10n = AppLocalizations.of(context);
    final model = widget.model;
    final onRetry = widget.onRetry;
    final opens = widget.onOpen != null;
    final segments = SizedBox(
      width: _segmentsWidth(context, [l10n.libraryFront, l10n.libraryBack]),
      child: ListenableBuilder(
        listenable: _camera,
        builder: (context, _) => ForgeSegmentedControl<bool>(
          segments: [
            ForgeSegment(value: true, label: l10n.libraryFront),
            ForgeSegment(value: false, label: l10n.libraryBack),
          ],
          selected: math.cos(_camera.yaw) >= 0,
          onChanged: (front) =>
              _camera.animateTo(front ? 0 : math.pi, 0, _camera.zoom),
        ),
      ),
    );
    final scrubbed = _scrubbed;
    final Widget content;
    if (model != null) {
      final viewer = ModelViewer(
        model: model,
        controller: _camera,
        baseColor: muscleModelBase(p),
        partColors: {
          ...muscleMeshColors(widget.colors),
          ...muscleMeshColors({?scrubbed: GwColors.of(context).heatHigh}),
        },
        outlinedParts: {...?scrubbed?.meshNames},
        outlineColor: p.ink,
        selectable: opens ? (part) => muscleOfMesh(part) != null : null,
        onPartTap: opens ? _open : null,
        onScrub: opens ? _onScrub : null,
        onScrubEnd: opens ? _onScrubEnd : null,
        semanticLabel: widget.semanticLabel,
      );
      content = Stack(
        children: [
          Positioned.fill(child: widget.frame?.call(viewer) ?? viewer),
          if (widget.sides)
            PositionedDirectional(top: 10, end: 10, child: segments),
          if (scrubbed != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: IgnorePointer(child: _ScrubBar(scrubbed)),
            ),
        ],
      );
    } else if (onRetry != null) {
      content = Center(
        child: ErrorView(
          title: l10n.bodyModelFailedTitle,
          message: widget.message!,
          retryLabel: l10n.retry,
          onRetry: onRetry,
        ),
      );
    } else {
      content = Stack(
        children: [
          const Center(child: _SkeletonFigure()),
          if (widget.sides)
            PositionedDirectional(
              top: 10,
              end: 10,
              child: IgnorePointer(
                child: Opacity(opacity: 0.5, child: segments),
              ),
            ),
        ],
      );
    }
    final footer = widget.footer;
    final framed = footer == null
        ? content
        : Column(
            children: [
              Expanded(child: content),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
                child: footer,
              ),
            ],
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(style.radii.lg),
        border: Border.all(color: p.line),
        gradient: model == null
            ? null
            : RadialGradient(
                center: const Alignment(0, -0.1),
                radius: 0.7,
                colors: [p.accentSoft, p.surface],
              ),
        color: model == null ? p.surface : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(style.radii.lg),
        child: framed,
      ),
    );
  }
}

/// The muscle under the finger while sliding, and that releasing opens it.
class _ScrubBar extends StatelessWidget {
  const _ScrubBar(this.muscle);
  final Muscle muscle;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final p = style.colors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(style.radii.lg),
        border: Border.all(color: p.line),
      ),
      child: Row(
        spacing: Gap.sm,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: GwColors.of(context).heatHigh,
            ),
          ),
          Expanded(
            child: Text(l10n.muscleName(muscle), style: text.titleMedium),
          ),
          Text(
            l10n.muscleModelRelease,
            style: text.labelMedium!.copyWith(
              fontWeight: FontWeight.w400,
              color: p.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// A body made of shimmering bars while the model loads.
class _SkeletonFigure extends StatelessWidget {
  const _SkeletonFigure();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: Gap.sm,
    children: [
      SkeletonBar(width: 40, height: 40),
      SkeletonBar(width: 104, height: 116, radius: 24),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          SkeletonBar(width: 36, height: 110),
          SkeletonBar(width: 36, height: 110),
        ],
      ),
    ],
  );
}

/// The body's front and back side by side, still, under a [title]: the
/// [main] muscles in heat-high, the [secondary] ones in the lighter green
/// of the same family and the rest of the body very light, each figure filling its half,
/// with a legend naming them. The legend shows also while the model loads
/// (a shimmering figure per side) and when it could not load (the error
/// and Retry in place of the figures). A [header] can take the title's
/// place (tabs) and a [stage] the figures' place.
class MuscleModelPair extends StatelessWidget {
  const MuscleModelPair({
    super.key,
    required Model3D this.model,
    this.title,
    this.header,
    this.stage,
    required this.main,
    this.secondary = const [],
  }) : assert((title == null) != (header == null), 'A title or a header.'),
       onRetry = null;

  const MuscleModelPair.loading({
    super.key,
    required String this.title,
    required this.main,
    this.secondary = const [],
  }) : model = null,
       header = null,
       stage = null,
       onRetry = null;

  const MuscleModelPair.failed({
    super.key,
    required String this.title,
    required this.main,
    this.secondary = const [],
    required VoidCallback this.onRetry,
  }) : model = null,
       header = null,
       stage = null;

  final Model3D? model;
  final String? title;
  final Widget? header;
  final Widget? stage;
  final List<Muscle> main;
  final List<Muscle> secondary;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final p = style.colors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(Gap.md, 14, Gap.md, Gap.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(style.radii.lg),
        border: style.cardBorder == 0
            ? null
            : Border.all(color: p.line, width: style.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          header ?? Text(title!, style: text.titleMedium),
          if (onRetry case final onRetry?)
            ErrorView(
              title: l10n.muscleModelFailedTitle,
              message: l10n.muscleModelPairFailedDetail,
              retryLabel: l10n.retry,
              onRetry: onRetry,
              compact: true,
            )
          else
            stage ??
                MuscleFigures(model: model, main: main, secondary: secondary),
          MuscleLegend(main: main, secondary: secondary),
        ],
      ),
    );
  }
}

/// The body from the front and from the back side by side, still, each
/// figure filling its half: the [main] muscles in heat-high, the
/// [secondary] ones in the lighter green of the same family and the rest
/// very light. Without a [model] (loading) a shimmering figure per side.
class MuscleFigures extends StatelessWidget {
  const MuscleFigures({
    super.key,
    required this.model,
    required this.main,
    this.secondary = const [],
  });

  final Model3D? model;
  final List<Muscle> main;
  final List<Muscle> secondary;

  /// The model's height to width, as its figure stands.
  static const double aspect = 330 / 170;

  /// The zoom at which the figure fills its width: at zoom 1 the model's
  /// bounding sphere fits it, and the body model's sphere is 2.1 times as
  /// wide as the figure; a little under, as nearer parts look larger.
  static const double fill = 2;

  @override
  Widget build(BuildContext context) {
    final p = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final gw = GwColors.of(context);
    final colors = muscleMeshColors({
      for (final muscle in secondary) muscle: gw.muscleSecondary,
      for (final muscle in main) muscle: gw.heatHigh,
    });
    Widget side(String label, {required bool back}) => Column(
      spacing: 6,
      children: [
        AspectRatio(
          aspectRatio: 1 / aspect,
          child: switch (model) {
            final model? => StillMuscleModel(
              model: model,
              back: back,
              base: Color.lerp(p.surface, p.lineStrong, 0.25)!,
              colors: colors,
              zoom: fill,
            ),
            null => const FittedBox(child: _SkeletonFigure()),
          },
        ),
        Text(
          label,
          style: text.labelMedium!.copyWith(
            fontWeight: FontWeight.w400,
            color: p.inkMuted,
          ),
        ),
      ],
    );
    return Semantics(
      image: true,
      label: l10n.muscleNames([...main, ...secondary]),
      child: ExcludeSemantics(
        child: Row(
          spacing: 28,
          children: [
            Expanded(child: side(l10n.libraryFront, back: false)),
            Expanded(child: side(l10n.libraryBack, back: true)),
          ],
        ),
      ),
    );
  }
}

/// A dot and a line per group: the [main] muscles in heat-high, then the
/// [secondary] ones, if any, in the lighter green.
class MuscleLegend extends StatelessWidget {
  const MuscleLegend({
    super.key,
    required this.main,
    this.secondary = const [],
  });

  final List<Muscle> main;
  final List<Muscle> secondary;

  @override
  Widget build(BuildContext context) {
    final p = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final gw = GwColors.of(context);
    Widget legend(Color color, String label, List<Muscle> muscles) => Row(
      spacing: Gap.sm,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        Text(
          label,
          style: text.bodySmall!.copyWith(
            fontWeight: FontWeight.w600,
            color: p.ink,
          ),
        ),
        Flexible(child: Text(l10n.muscleNames(muscles), style: text.bodySmall)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        legend(gw.heatHigh, l10n.muscleModelMain, main),
        if (secondary.isNotEmpty)
          legend(gw.muscleSecondary, l10n.muscleModelSecondary, secondary),
      ],
    );
  }
}

/// The model held still, facing the front or the [back], at [zoom], in
/// [base] with a colour per mesh in [colors].
class StillMuscleModel extends StatefulWidget {
  const StillMuscleModel({
    super.key,
    required this.model,
    required this.back,
    required this.base,
    required this.colors,
    this.zoom = 1,
  });

  final Model3D model;
  final bool back;
  final Color base;
  final Map<String, Color> colors;
  final double zoom;

  @override
  State<StillMuscleModel> createState() => _StillMuscleModelState();
}

class _StillMuscleModelState extends State<StillMuscleModel> {
  late final _camera = ModelViewerController(
    yaw: widget.back ? math.pi : 0,
    zoom: widget.zoom,
  );

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ModelViewer(
    model: widget.model,
    controller: _camera,
    interactive: false,
    baseColor: widget.base,
    partColors: widget.colors,
  );
}
