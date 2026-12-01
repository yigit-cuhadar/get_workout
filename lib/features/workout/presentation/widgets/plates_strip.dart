import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../../core/widgets/plate_calculator.dart';
import '../../../../l10n/app_localizations.dart';

/// The band under the set panel's values on a barbell exercise, in one of
/// three forms: [PlatesStrip] with the loaded bar, [PlatesStrip.locked] as
/// a free user's placeholder, and [PlatesStrip.collapsed] as the "Plates"
/// row both fold to. The arrow of the first two calls [onToggle], and so
/// does a tap on the collapsed row.
class PlatesStrip extends StatelessWidget {
  /// The bar of one side with its [plates]: [title] over [summary], if any. A tap
  /// opens the full plate view through [onOpen] (none for a load below the
  /// bar).
  const PlatesStrip({
    super.key,
    required List<PlateStack> this.plates,
    required String this.title,
    this.summary,
    this.onOpen,
    required this.onToggle,
  }) : _form = _Form.loaded;

  /// A plain row naming the feature with its Premium tag; a tap goes to
  /// [onOpen], the paywall.
  const PlatesStrip.locked({
    super.key,
    required VoidCallback this.onOpen,
    required this.onToggle,
  }) : plates = null,
       title = null,
       summary = null,
       _form = _Form.locked;

  const PlatesStrip.collapsed({super.key, required this.onToggle})
    : plates = null,
      title = null,
      summary = null,
      onOpen = null,
      _form = _Form.collapsed;

  final List<PlateStack>? plates;
  final String? title;
  final String? summary;
  final VoidCallback? onOpen;
  final VoidCallback onToggle;
  final _Form _form;

  /// The bar drawing's width.
  static const _barWidth = 120.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final collapsed = _form == _Form.collapsed;
    final content = switch (_form) {
      _Form.loaded => [
        SizedBox(
          width: _barWidth,
          child: PlateBar(plates: plates!),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title!,
                style: style.data.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                ),
              ),
              if (summary case final summary?)
                Text(
                  summary,
                  style: text.labelMedium!.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
      _Form.locked => [
        ForgeIcon(ForgeIcons.lock, size: 18, color: colors.inkMuted),
        Expanded(
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.platesPerSide, style: text.bodyMedium),
              ForgeTag(l10n.cataloguePremium, kind: ForgeTagKind.premium),
            ],
          ),
        ),
      ],
      _Form.collapsed => [
        Expanded(
          child: Text(
            l10n.setPanelPlates,
            style: text.labelLarge!.copyWith(color: colors.inkMuted),
          ),
        ),
        ForgeIcon(
          ForgeIcons.expandMore,
          size: ForgeIconButton.iconSize,
          color: colors.inkMuted,
        ),
      ],
    };
    final body = Row(spacing: Gap.sm, children: content);
    final decoration = BoxDecoration(
      color: colors.surfaceSunken,
      borderRadius: BorderRadius.circular(style.radii.md),
    );
    const padding = EdgeInsetsDirectional.only(start: Gap.sm + 4);
    if (collapsed) {
      return Semantics(
        button: true,
        label: l10n.setPanelPlates,
        hint: l10n.platesShow,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onToggle,
          child: Container(
            constraints: const BoxConstraints(minHeight: ForgeTheme.tapMin),
            padding: padding.add(const EdgeInsetsDirectional.only(end: 8)),
            decoration: decoration,
            child: body,
          ),
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: ForgeTheme.tapMin),
      padding: padding,
      decoration: decoration,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: onOpen != null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: body,
                ),
              ),
            ),
          ),
          ForgeIconButton(
            icon: ForgeIcons.expandLess,
            label: l10n.platesHide,
            onPressed: onToggle,
          ),
        ],
      ),
    );
  }
}

enum _Form { loaded, locked, collapsed }
