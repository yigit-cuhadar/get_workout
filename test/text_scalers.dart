import 'package:material_ui/material_ui.dart';

/// A non-linear text scale after Android 14's: small text grows by twice,
/// large text by 1.3, sizes between in proportion.
class NonLinearScaler extends TextScaler {
  const NonLinearScaler();

  static const double _small = 12;
  static const double _large = 40;

  @override
  double scale(double fontSize) {
    final t = ((fontSize - _small) / (_large - _small)).clamp(0.0, 1.0);
    return fontSize * (2 - 0.7 * t);
  }

  @override
  double get textScaleFactor => 2;
}
