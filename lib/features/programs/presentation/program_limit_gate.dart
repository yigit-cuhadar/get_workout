import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:material_ui/material_ui.dart';

import '../../analytics/domain/analytics.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/program_limit.dart';

/// The gate every way of adding a program goes through.
extension ProgramLimitGate on BuildContext {
  /// True when a program may be added to the [count] the user has. A free
  /// user at the limit gets the paywall and true only if they bought
  /// Premium there; an unknown status never limits.
  Future<bool> requireProgramSlot(int count) {
    if (!programLimitReached(count)) return Future.value(true);
    final premium = switch (premiumStatusOf(read<EntitlementCubit>().state)) {
      PremiumStatus.unknown => null,
      PremiumStatus.free => false,
      PremiumStatus.premium => true,
    };
    return programLimited(count: count, premium: premium)
        ? unlockPremium(PremiumFeature.programLimit)
        : Future.value(true);
  }
}
