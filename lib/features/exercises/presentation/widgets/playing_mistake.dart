import 'dart:ui';

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

/// The mistake playing on the stage, on its foot over the floor: its
/// [number], its [text] on up to two lines and × ([onClose]) back to the
/// correct form.
class PlayingMistake extends StatelessWidget {
  const PlayingMistake({
    super.key,
    required this.number,
    required this.text,
    required this.onClose,
  });

  final int number;
  final String text;
  final VoidCallback onClose;

  static const double _badge = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    final p = style.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(style.radii.md),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(Gap.sm, 2, 2, 2),
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(style.radii.md),
            border: Border.all(color: p.danger, width: 1.5),
          ),
          child: Row(
            spacing: Gap.sm,
            children: [
              Container(
                width: _badge,
                height: _badge,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(p.surface, p.danger, 0.14),
                ),
                child: Text(
                  '$number',
                  style: style.data.copyWith(color: p.danger),
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(color: p.ink, fontWeight: FontWeight.w500),
                ),
              ),
              ForgeIconButton(
                icon: ForgeIcons.close,
                label: l10n.motionBackToCorrect,
                variant: ForgeIconButtonVariant.ink,
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
