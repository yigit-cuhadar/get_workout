import 'dart:async';

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../subscription/presentation/premium.dart';

/// [child], the recovery map, behind the Premium lock while [locked]. The
/// one place the map's free look is drawn, for the Today card and its page.
class RecoveryLock extends StatelessWidget {
  const RecoveryLock({super.key, required this.locked, required this.child});
  final bool locked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LockedContent(
      locked: locked,
      title: l10n.recoveryLockedTitle,
      detail: l10n.recoveryLockedDetail,
      actionLabel: l10n.premiumGet,
      onAction: () => unawaited(context.unlockPremium(PremiumFeature.recovery)),
      child: child,
    );
  }
}
