import 'dart:math' as math;

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The width of a small two-way [ForgeSegmentedControl] over a model, such
/// as Front / Back: [_min], or wider when a language's [labels] need it to
/// show each whole in its equal half. Measured as the control draws its
/// chosen label: bodySmall in w600, bold when the system asks, with the
/// text scaler and locale. Each segment pads its label by [Gap.sm] a side;
/// the track adds 3 a side and 2 between.
double switchWidth(BuildContext context, List<String> labels) {
  var style = DefaultTextStyle.of(context).style.merge(
    Theme.of(context).textTheme.bodySmall!
        .copyWith(fontWeight: FontWeight.w600),
  );
  if (MediaQuery.boldTextOf(context)) {
    style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
  }
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.maxIntrinsicWidth);
    painter.dispose();
  }
  return math
      .max(
        _min,
        labels.length * (widest + 2 * Gap.sm) + 6 + 2 * (labels.length - 1),
      )
      .ceilToDouble();
}

const double _min = 120;
