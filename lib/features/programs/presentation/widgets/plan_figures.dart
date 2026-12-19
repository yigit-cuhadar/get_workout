import 'dart:math' as math;

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The plan stage's figures side by side, each over its caption in [muted],
/// between thin rules: "34–51 min" over "per workout". All figures share one
/// size, the largest up to 20 at which the widest fits its share of the row
/// on one line. The shrink makes up only for a long word, never for the
/// user's text size: it stops at the size that fits at text scale 1, and
/// figures still too wide there wrap. Captions stay in line either way.
class PlanFigures extends StatelessWidget {
  const PlanFigures(this.figures, {super.key, required this.muted});

  /// Each figure with its caption.
  final List<(String, String)> figures;
  final Color muted;

  static const double _size = 20;
  static const double _rule = 1;

  /// Halvings of the size range in the search for the fitting size.
  static const int _steps = 12;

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
    // Measured as Text draws it.
    final drawnStyle = MediaQuery.boldTextOf(context)
        ? figureStyle.merge(const TextStyle(fontWeight: FontWeight.bold))
        : figureStyle;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);

    // Every line takes the app font's metrics at [size]: a figure with a
    // unit in a script that font lacks ("10 สัปดาห์") would otherwise take
    // the fallback font's taller ascent and sit lower than a bare "81".
    StrutStyle strut(double size) => StrutStyle.fromTextStyle(
      figureStyle.copyWith(fontSize: size),
      forceStrutHeight: true,
    );

    TextPainter painter(String figure, double size, TextScaler scaler) =>
        TextPainter(
          text: TextSpan(
            text: figure,
            style: drawnStyle.copyWith(fontSize: size),
          ),
          textDirection: direction,
          textScaler: scaler,
          strutStyle: strut(size),
          locale: locale,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final share =
            (constraints.maxWidth -
                (figures.length - 1) * (2 * Gap.sm + _rule)) /
            figures.length;

        bool fits(double size, TextScaler scaler) => figures.every((figure) {
          final measure = painter(figure.$1, size, scaler)..layout();
          final width = measure.width;
          measure.dispose();
          return width <= share;
        });

        // The largest size in [low, high] that [test] accepts, or [low] when
        // none does.
        double largest(double low, double high, bool Function(double) test) {
          if (test(high)) return high;
          for (var i = 0; i < _steps; i++) {
            final middle = (low + high) / 2;
            if (test(middle)) {
              low = middle;
            } else {
              high = middle;
            }
          }
          return low;
        }

        final size = largest(
          largest(0, _size, (size) => fits(size, TextScaler.noScaling)),
          _size,
          (size) => fits(size, scaler),
        );
        // Wrapped figures may take more lines than their neighbours; each
        // gets the tallest one's height so the captions stay in line.
        final height = figures
            .map((figure) {
              final measure = painter(figure.$1, size, scaler)
                ..layout(maxWidth: share);
              final height = measure.height;
              measure.dispose();
              return height;
            })
            .reduce(math.max);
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
                        Container(
                          constraints: BoxConstraints(minHeight: height),
                          alignment: AlignmentDirectional.topStart,
                          child: Text(
                            figure,
                            style: figureStyle.copyWith(fontSize: size),
                            strutStyle: strut(size),
                          ),
                        ),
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
}
