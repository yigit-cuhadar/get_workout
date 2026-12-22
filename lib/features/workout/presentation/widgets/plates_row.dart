import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/plate_calculator.dart';
import '../../../../l10n/app_localizations.dart';

/// The bar's plates in a set's options, in a card: one side of the bar with
/// its [plates], the [title] ("32.5 kg / side") over the [summary]. A tap
/// opens the plate view ([onTap]; none for a load below the bar).
/// [PlatesRow.locked] names them with a Premium tag for a free user, and a
/// tap opens the paywall.
class PlatesRow extends StatelessWidget {
  const PlatesRow({
    super.key,
    required List<PlateStack> this.plates,
    required String this.title,
    this.summary,
    this.onTap,
  });

  const PlatesRow.locked({super.key, required VoidCallback this.onTap})
    : plates = null,
      title = null,
      summary = null;

  final List<PlateStack>? plates;
  final String? title;
  final String? summary;
  final VoidCallback? onTap;

  static const double _barWidth = 88;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final plates = this.plates;
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: ForgeTheme.tapMin),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: Gap.sm),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(style.radii.lg),
            border: style.cardBorder == 0
                ? null
                : Border.all(color: colors.line, width: style.cardBorder),
          ),
          child: Row(
            spacing: 12,
            children: [
              if (plates != null) ...[
                ExcludeSemantics(
                  child: SizedBox(
                    width: _barWidth,
                    child: PlateBar(plates: plates),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title!, style: text.titleMedium),
                      if (summary case final summary?)
                        Text(summary, style: text.bodySmall),
                    ],
                  ),
                ),
              ] else ...[
                ForgeIcon(ForgeIcons.lock, size: 18, color: colors.inkMuted),
                Expanded(
                  child: Wrap(
                    spacing: Gap.sm,
                    runSpacing: Gap.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l10n.platesPerSide, style: text.bodyMedium),
                      ForgeTag(
                        l10n.cataloguePremium,
                        kind: ForgeTagKind.premium,
                      ),
                    ],
                  ),
                ),
              ],
              if (onTap != null)
                ForgeIcon(
                  ForgeIcons.chevronRight,
                  size: 18,
                  color: colors.inkMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
