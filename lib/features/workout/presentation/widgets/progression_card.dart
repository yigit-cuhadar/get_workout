import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../../l10n/app_localizations.dart';
import 'large_text.dart';

/// The band under an exercise card with today's target: a trending-up icon
/// and [title] (`Today: 85 kg × 6–8`), the [stepLabel] chip that opens the
/// weight step through [onStep] (none for an exercise without a load), the
/// [reason] under them and Use and Not today.
class ProgressionSuggestion extends StatelessWidget {
  const ProgressionSuggestion({
    super.key,
    required this.title,
    required this.reason,
    required this.stepLabel,
    required this.onStep,
    required this.onUse,
    required this.onNotToday,
  });

  final String title;
  final String reason;
  final String? stepLabel;
  final VoidCallback onStep;
  final VoidCallback onUse;
  final VoidCallback onNotToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    return _Band(
      tint: colors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.sm,
        children: [
          Row(
            spacing: Gap.sm,
            children: [
              ForgeIcon(ForgeIcons.trendingUp, size: 16, color: colors.success),
              Expanded(
                child: Text(
                  title,
                  style: text.labelLarge!.copyWith(color: colors.ink),
                ),
              ),
              if (stepLabel case final label?)
                // A chip's height does not grow with its text.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: largestTightText,
                  child: ForgeChip.menu(label: label, onPressed: onStep),
                ),
            ],
          ),
          Text(reason, style: text.bodySmall!.copyWith(color: colors.inkMuted)),
          Row(
            spacing: Gap.sm,
            children: [
              ForgeButton(
                label: l10n.progressionUse,
                size: ForgeButtonSize.small,
                onPressed: onUse,
              ),
              ForgeButton(
                label: l10n.progressionNotToday,
                variant: ForgeButtonVariant.text,
                size: ForgeButtonSize.small,
                onPressed: onNotToday,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The one line that says auto-fill changed the targets, with Undo.
class ProgressionAutofilled extends StatelessWidget {
  const ProgressionAutofilled({
    super.key,
    required this.text,
    required this.onUndo,
  });

  final String text;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    return _Band(
      tint: colors.success,
      child: Row(
        spacing: Gap.sm,
        children: [
          ForgeIcon(ForgeIcons.trendingUp, size: 16, color: colors.success),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: colors.ink),
            ),
          ),
          ForgeButton(
            label: l10n.progressionUndo,
            variant: ForgeButtonVariant.text,
            size: ForgeButtonSize.small,
            onPressed: onUndo,
          ),
        ],
      ),
    );
  }
}

/// A free user's "Today's target is ready": the Premium tag, a ✕ that
/// closes it through [onClose] and See Premium through [onSeePremium].
class ProgressionLocked extends StatelessWidget {
  const ProgressionLocked({
    super.key,
    required this.title,
    required this.onSeePremium,
    required this.onClose,
  });

  final String title;
  final VoidCallback onSeePremium;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    return _Band(
      tint: colors.inkMuted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.sm,
        children: [
          Row(
            spacing: Gap.sm,
            children: [
              ForgeIcon(ForgeIcons.lock, size: 16, color: colors.inkMuted),
              Expanded(
                child: Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: text.labelLarge!.copyWith(color: colors.ink),
                    ),
                    ForgeTag(l10n.cataloguePremium, kind: ForgeTagKind.premium),
                  ],
                ),
              ),
              ForgeIconButton(
                icon: ForgeIcons.close,
                label: l10n.close,
                onPressed: onClose,
              ),
            ],
          ),
          Text(
            l10n.progressionLockedText,
            style: text.bodySmall!.copyWith(color: colors.inkMuted),
          ),
          ForgeButton(
            label: l10n.progressionSeePremium,
            variant: ForgeButtonVariant.secondary,
            size: ForgeButtonSize.small,
            onPressed: onSeePremium,
          ),
        ],
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({required this.tint, required this.child});

  final Color tint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          tint.withValues(alpha: 0.14),
          style.colors.surface,
        ),
        borderRadius: BorderRadius.circular(style.radii.md),
      ),
      child: child,
    );
  }
}
