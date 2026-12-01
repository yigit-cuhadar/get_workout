import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/recovery.dart';

/// The hours until a muscle is ready, at least 1.
int recoveryHours(Duration readyIn) =>
    (readyIn.inMinutes / 60).round().clamp(1, 999);

extension ReadinessStyle on Readiness {
  Color colorIn(BuildContext context) => switch (this) {
    Readiness.ready => ForgeStyle.of(context).colors.success,
    Readiness.recovering => GwColors.of(context).recovering,
    Readiness.tired => ForgeStyle.of(context).colors.danger,
  };

  String label(AppLocalizations l10n) => switch (this) {
    Readiness.ready => l10n.recoveryReady,
    Readiness.recovering => l10n.recoveryRecovering,
    Readiness.tired => l10n.recoveryTired,
  };
}

/// A state's colour with its [label].
class ReadinessSwatch extends StatelessWidget {
  const ReadinessSwatch(this.readiness, {super.key, required this.label});
  final Readiness readiness;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Gap.xs,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: readiness.colorIn(context),
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 10),
        ),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

/// The three states' colours with their names.
class ReadinessKey extends StatelessWidget {
  const ReadinessKey({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Gap.md,
      runSpacing: Gap.xs,
      children: [
        for (final readiness in Readiness.values)
          ReadinessSwatch(readiness, label: readiness.label(l10n)),
      ],
    );
  }
}
