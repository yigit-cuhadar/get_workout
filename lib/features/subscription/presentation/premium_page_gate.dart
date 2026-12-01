import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../analytics/domain/analytics.dart';
import 'premium.dart';

/// A premium page reached any way but its own entry (a link): a free user
/// gets the paywall over it, and leaves to Today unless they unlock it
/// there. Shows [child] meanwhile, and always while the status is unknown.
class PremiumPageGate extends StatefulWidget {
  const PremiumPageGate({
    super.key,
    required this.feature,
    required this.child,
  });

  final PremiumFeature feature;
  final Widget child;

  @override
  State<PremiumPageGate> createState() => _PremiumPageGateState();
}

class _PremiumPageGateState extends State<PremiumPageGate> {
  bool _asked = false;

  Future<void> _ask() async {
    // Pages stacked on one link ask once: the first one's answer leaves them
    // all or unlocks them all.
    if (_asked || !mounted || paywallOpen(GoRouter.of(context))) return;
    _asked = true;
    final unlocked = await context.unlockPremium(widget.feature);
    if (!unlocked && mounted) context.go(Routes.today);
  }

  @override
  Widget build(BuildContext context) {
    if (context.watchPremium() == PremiumStatus.free && !_asked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    }
    return widget.child;
  }
}
