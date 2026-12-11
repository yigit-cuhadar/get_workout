import 'package:material_ui/material_ui.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

import '../domain/paywall_benefits.dart';

/// Debug builds on the fake store only: steers the fake and picks the
/// paywall layout for device checks. Developer tooling, so its text is not
/// localized.
class FakeStoreControls extends StatefulWidget {
  const FakeStoreControls(
    this.store, {
    super.key,
    required this.paywallLayout,
    required this.paywallBenefits,
  });

  final FakePurchasesRepository store;
  final PaywallLayoutOverride paywallLayout;
  final PaywallBenefitsOverride paywallBenefits;

  @override
  State<FakeStoreControls> createState() => _FakeStoreControlsState();
}

class _FakeStoreControlsState extends State<FakeStoreControls> {
  static const _failures = <String, Failure?>{
    'Succeed': null,
    'Cancel': PurchaseFailure(PurchaseFailureReason.cancelled),
    'Pending': PurchaseFailure(PurchaseFailureReason.pending),
    'Store unavailable': PurchaseFailure(
      PurchaseFailureReason.storeUnavailable,
    ),
    'No network': NetworkFailure(),
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ListTile(title: Text('Fake store (debug)')),
      ListTile(
        title: const Text('Store calls'),
        trailing: DropdownButton<Failure?>(
          value: widget.store.failure,
          items: [
            for (final MapEntry(:key, :value) in _failures.entries)
              DropdownMenuItem(value: value, child: Text(key)),
          ],
          onChanged: (failure) =>
              setState(() => widget.store.failure = failure),
        ),
      ),
      ListTile(
        title: const Text('Approve pending purchase'),
        onTap: widget.store.approvePending,
      ),
      ListTile(
        title: const Text('Turn off auto-renew'),
        onTap: widget.store.cancelRenewal,
      ),
      ListTile(
        title: const Text('End subscription now (win-back)'),
        onTap: widget.store.lapse,
      ),
      SwitchListTile(
        title: const Text('Offering dismissible'),
        value: offeringDismissible(widget.store.metadata),
        onChanged: (dismissible) => setState(
          () => widget.store.metadata = {dismissibleKey: dismissible},
        ),
      ),
      ListTile(
        title: const Text('Paywall layout'),
        trailing: DropdownButton<PaywallLayout?>(
          value: widget.paywallLayout.layout,
          items: const [
            DropdownMenuItem(child: Text('Remote Config')),
            DropdownMenuItem(
              value: PaywallLayout.list,
              child: Text('A: plan list'),
            ),
            DropdownMenuItem(
              value: PaywallLayout.cards,
              child: Text('B: plan cards'),
            ),
            DropdownMenuItem(
              value: PaywallLayout.single,
              child: Text('C: one plan'),
            ),
          ],
          onChanged: (layout) =>
              setState(() => widget.paywallLayout.layout = layout),
        ),
      ),
      ListTile(
        title: const Text('Paywall benefits'),
        trailing: DropdownButton<PaywallBenefits?>(
          value: widget.paywallBenefits.benefits,
          items: const [
            DropdownMenuItem(child: Text('Remote Config')),
            DropdownMenuItem(value: PaywallBenefits.rows, child: Text('Rows')),
            DropdownMenuItem(
              value: PaywallBenefits.table,
              child: Text('Table'),
            ),
          ],
          onChanged: (benefits) =>
              setState(() => widget.paywallBenefits.benefits = benefits),
        ),
      ),
    ],
  );
}
