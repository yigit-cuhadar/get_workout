import 'package:flutter/widgets.dart';

double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(100) / 100;

/// Whether the text is so large that what the workout page sets side by
/// side goes on two lines.
bool isLargeText(BuildContext context) => textScaleOf(context) > 1.2;
