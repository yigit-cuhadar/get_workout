import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

extension LtrFigure on AppLocalizations {
  /// [figure] kept left to right in a right-to-left language, so a weight
  /// such as `102 kg` or a set such as `62.5 kg × 8` does not come apart
  /// around its space or operator.
  String ltrFigure(String figure) =>
      Bidi.isRtlLanguage(localeName) ? '\u2066$figure\u2069' : figure;
}
