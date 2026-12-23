import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:forge_ui/forge_ui.dart';

/// A warm-up's and a drop set's mark in a set bubble: the English initials
/// in every language, as lifters write them.
const warmupMark = 'W';
const dropMark = 'D';

/// One set as a circle with its [label] in mono: a done set filled in
/// accent, the [selected] one, still to do, ringed 2.5px in accent, a
/// pending set ringed 1.5px in line-strong; a [warmup]'s ring is dashed. A
/// [small] bubble (28px) stands for a set in a line of text, such as a
/// warm-up set's row or the set table. [SetBubble.letter] is a superset's
/// group letter: small, on the sunken fill (the surface fill when it sits
/// [onSunken]), no ring.
class SetBubble extends StatelessWidget {
  const SetBubble({
    super.key,
    required this.label,
    required this.semanticLabel,
    this.done = false,
    this.selected = false,
    this.warmup = false,
    this.small = false,
  }) : letter = false,
       onSunken = false;

  /// A group letter: no set. The [current] exercise's is filled in accent.
  const SetBubble.letter(
    this.label, {
    super.key,
    this.onSunken = false,
    bool current = false,
  }) : semanticLabel = label,
       done = current,
       selected = false,
       warmup = false,
       small = true,
       letter = true;

  final String label;
  final String semanticLabel;

  final bool done;
  final bool selected;
  final bool warmup;
  final bool small;
  final bool letter;

  /// A [letter] on the sunken fill, so filled with the surface.
  final bool onSunken;

  static const double diameter = 48;
  static const double smallDiameter = 28;

  /// The side of a bubble, grown with the text scale so its label fits.
  static double sizeOf(BuildContext context, {bool small = false}) {
    final side = small ? smallDiameter : diameter;
    return math.max(side, MediaQuery.textScalerOf(context).scale(side));
  }

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final size = sizeOf(context, small: small);
    final ring = done || letter
        ? null
        : selected
        ? (colors.accent, 2.5)
        : (colors.lineStrong, 1.5);
    final labelStyle = style.data.copyWith(
      fontSize: small
          ? 11
          : selected
          ? 15
          : 14,
      height: 1,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      color: done
          ? colors.onAccent
          : selected
          ? colors.accent
          : colors.ink,
    );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _BubblePainter(
          fill: done
              ? colors.accent
              : letter && !onSunken
              ? colors.surfaceSunken
              : colors.surface,
          ring: ring?.$1,
          ringWidth: ring?.$2 ?? 0,
          dashed: warmup,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(child: Text(label, style: labelStyle, maxLines: 1)),
        ),
      ),
    );
  }
}

/// The disc and its ring inside the edge.
class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.fill,
    required this.ring,
    required this.ringWidth,
    required this.dashed,
  });

  final Color fill;
  final Color? ring;
  final double ringWidth;
  final bool dashed;

  static const int _dashes = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(center, radius, Paint()..color = fill);
    if (ring case final ring?) {
      _circle(canvas, center, radius - ringWidth / 2, ring, ringWidth);
    }
  }

  void _circle(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double width,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (!dashed) return canvas.drawCircle(center, radius, paint);
    final rect = Rect.fromCircle(center: center, radius: radius);
    const sweep = math.pi / _dashes;
    for (var i = 0; i < _dashes; i++) {
      canvas.drawArc(rect, i * 2 * sweep, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.fill != fill ||
      old.ring != ring ||
      old.ringWidth != ringWidth ||
      old.dashed != dashed;
}
