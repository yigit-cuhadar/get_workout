import 'package:flutter/widgets.dart';

double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(100) / 100;

/// Whether the text is so large that what the workout page sets side by
/// side goes on two lines.
bool isLargeText(BuildContext context) => textScaleOf(context) > 1.2;

/// How wide [text] is on one line in [style], as a [Text] there draws it.
double textWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
