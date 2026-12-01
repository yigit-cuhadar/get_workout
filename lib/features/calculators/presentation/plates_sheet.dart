import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/domain/user_settings.dart';
import '../domain/plates.dart';
import 'calculator_format.dart';
import 'plates_page.dart';

/// The full plate view of a [load] for [targetKg] on a [barKg] bar, as a
/// sheet, in the units of [settings]: what the Plates calculator shows for
/// that weight.
Future<void> showPlatesSheet(
  BuildContext context, {
  required PlateLoad load,
  required double targetKg,
  required double barKg,
  required UserSettings settings,
}) {
  final l10n = AppLocalizations.of(context);
  final format = CalculatorFormat(
    l10n,
    weightUnit: settings.weightUnit,
    lengthUnit: settings.lengthUnit,
  );
  return showForgeBottomSheet<void>(
    context: context,
    builder: (_) => ForgeBottomSheet(
      title: l10n.calcPlatesTitle,
      child: SingleChildScrollView(
        child: PlateLoadCard(load, format, target: targetKg, barKg: barKg),
      ),
    ),
  );
}
