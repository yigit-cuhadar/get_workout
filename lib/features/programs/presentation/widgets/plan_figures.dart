import 'dart:math' as math;

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The plan stage's figures side by side, each over its caption in [muted],
/// between thin rules: "34–51 min" over "per workout". Each figure keeps to
/// one line: when the widest would not fit its share of the row, every
/// figure shrinks by the same factor, so they stay one size and their
/// captions in line.
class PlanFigures extends StatelessWidget {
  const PlanFigures(this.figures, {super.key, required this.muted});

  /// Each figure with its caption.
  final List<(String, String)> figures;
  final Color muted;

  static const double _size = 20;
  static const double _rule = 1;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final figureStyle = DefaultTextStyle.of(context).style.merge(
      style.data.copyWith(
        fontSize: _size,
        fontWeight: FontWeight.w600,
        color: colors.onFeatured,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final share =
            (constraints.maxWidth -
                (figures.length - 1) * (2 * Gap.sm + _rule)) /
            figures.length;
        final widest = figures
            .map((figure) => _width(context, figure.$1, figureStyle))
            .reduce(math.max);
        final fitted = widest > share
            ? figureStyle.copyWith(fontSize: _size * share / widest)
            : figureStyle;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (figure, caption)) in figures.indexed) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                    child: Container(
                      width: _rule,
                      color: colors.onFeatured.withValues(alpha: 0.2),
                    ),
                  ),
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(figure, style: fitted, softWrap: false),
                        Text(
                          caption,
                          style: text.labelSmall!.copyWith(
                            fontWeight: FontWeight.w400,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  double _width(BuildContext context, String figure, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: figure, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}
