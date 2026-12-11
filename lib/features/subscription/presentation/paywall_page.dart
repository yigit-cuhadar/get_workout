import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../app/legal_links.dart';
import '../../../core/open_link.dart';
import '../../../l10n/app_localizations.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/muscle_heat.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../core/widgets/stage_samples.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/body_model_cubit.dart';
import '../../notifications/presentation/notifications_cubit.dart';
import '../../profile/domain/obstacle.dart';
import '../../profile/presentation/onboarding_info.dart';
import '../../programs/domain/program_limit.dart';
import '../../programs/presentation/program_catalogue_cubit.dart';
import '../domain/paywall_benefits.dart';
import '../domain/paywall_moment.dart';
import 'premium_paywall_cubit.dart';
import 'subscription_text.dart';

/// The Premium paywall: Forge's [SubscriptionPlans] fed from
/// [PremiumPaywallCubit]. Pops with true once the user has Premium, also
/// when they already had it on opening. Opened at [moment] (null: by the
/// user), it may not be closable ([PremiumPaywallCubit.closable]): no close
/// button, back or drag down.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.moment});

  final PaywallMoment? moment;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  late final _cubit = sl<PremiumPaywallCubit>(param1: widget.moment)..load();

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<PaywallCubit>.value(
    value: _cubit,
    child: _PaywallView(_cubit),
  );
}

class _PaywallView extends StatefulWidget {
  const _PaywallView(this.cubit);

  final PremiumPaywallCubit cubit;

  @override
  State<_PaywallView> createState() => _PaywallViewState();
}

class _PaywallViewState extends State<_PaywallView> {
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    // For the recovery benefit's picture.
    unawaited(context.read<BodyModelCubit>().load());
    if (context.read<EntitlementCubit>().isActive) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _close(AppLocalizations.of(context).paywallPremiumActive),
      );
    }
  }

  /// Closes this paywall's own route, even when something is above it,
  /// with true once Premium is there, after showing [message].
  void _close(String? message, {bool premium = true}) {
    if (_closing || !mounted) return;
    _closing = true;
    if (message != null) _show(message);
    final route = ModalRoute.of(context);
    if (route == null) return;
    final navigator = Navigator.of(context);
    route.isCurrent
        ? navigator.pop(premium)
        : navigator.removeRoute(route, premium);
  }

  void _show(String message, {bool error = false}) =>
      showForgeSnackbar(context, message: message, error: error);

  void _onOutcome(PaywallState state) {
    final l10n = AppLocalizations.of(context);
    switch (state.outcome) {
      // A pending purchase shows its card in place of the plans.
      case null || PaywallOutcome.cancelled || PaywallOutcome.pending:
        return;
      case PaywallOutcome.purchased:
        _close(l10n.paywallPurchased);
      case PaywallOutcome.restored:
        _close(l10n.paywallRestored);
      case PaywallOutcome.nothingToRestore:
        _show(l10n.paywallNothingToRestore);
      case PaywallOutcome.notEntitled:
        _show(l10n.paywallNotEntitled, error: true);
      case PaywallOutcome.failed:
        _show(
          l10n.purchaseError(state.failure ?? const UnknownFailure()),
          error: true,
        );
    }
  }

  Future<void> _open(Uri uri) async {
    final failed = AppLocalizations.of(context).linkOpenFailed;
    if (await openLink(uri) || !mounted) return;
    _show(failed, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocListener(
      listeners: [
        BlocListener<PaywallCubit, PaywallState>(
          listenWhen: (previous, current) =>
              current.outcome != null && previous.outcome != current.outcome,
          listener: (_, state) => _onOutcome(state),
        ),
        // Premium arriving any other way: an approved pending purchase, or
        // a purchase made elsewhere. A purchase in progress reports itself.
        BlocListener<EntitlementCubit, EntitlementState>(
          listenWhen: (_, current) => current is EntitlementActive,
          listener: (context, _) {
            if (context.read<PaywallCubit>().state.isBusy) return;
            _close(l10n.paywallPremiumActive);
          },
        ),
      ],
      child: BlocBuilder<PaywallCubit, PaywallState>(
        builder: (context, state) => PopScope<bool>(
          canPop: widget.cubit.closable,
          onPopInvokedWithResult: (didPop, premium) {
            if (didPop && premium != true) widget.cubit.dismissed();
          },
          child: _plans(context, l10n, state),
        ),
      ),
    );
  }

  Widget _plans(
    BuildContext context,
    AppLocalizations l10n,
    PaywallState state,
  ) {
    final cubit = widget.cubit;
    final layout = cubit.layout;
    final plans = state.plans;
    final selected = state.selected;
    final monthly = plans
        .where((plan) => plan.period == PlanPeriod.monthly)
        .firstOrNull;
    // The single layout links to the plan after the shown one.
    final other = layout == PaywallLayout.single && plans.length > 1
        ? plans[(plans.indexOf(selected!) + 1) % plans.length]
        : null;
    final mayNotify = context.select(
      (NotificationsCubit cubit) => cubit.state.allowed == true,
    );
    return SubscriptionPlans(
      timeline: selected == null
          ? null
          : l10n.trialSteps(selected, DateTime.now(), mayNotify: mayNotify),
      onClose: cubit.closable ? () => _close(null, premium: false) : null,
      title: l10n.premiumTitle,
      hero: const _Hero(),
      benefits: switch (cubit.benefits) {
        PaywallBenefits.rows => const _BenefitRows(),
        PaywallBenefits.table => const _BenefitTable(),
      },
      layout: switch (layout) {
        PaywallLayout.list => SubscriptionLayout.rows,
        PaywallLayout.cards => SubscriptionLayout.tiles,
        PaywallLayout.single => SubscriptionLayout.single,
      },
      plans: [
        for (final plan in plans)
          l10n.paywallPlan(plan, layout, monthly: monthly),
      ],
      selected: selected == null ? -1 : plans.indexOf(selected),
      onSelected: (index) => cubit.select(plans[index]),
      purchaseLabel: selected == null
          ? l10n.paywallSubscribe
          : l10n.purchaseButton(selected),
      onPurchase: cubit.purchase,
      restoreLabel: l10n.paywallRestore,
      onRestore: cubit.restore,
      termsLabel: l10n.paywallTerms,
      onTerms: () => _open(LegalLinks.terms),
      privacyLabel: l10n.paywallPrivacy,
      onPrivacy: () => _open(LegalLinks.privacy),
      alternativeLabel: other == null ? null : l10n.paywallSeePlan(other),
      onAlternative: other == null ? null : () => cubit.select(other),
      loading: state.status == PaywallStatus.loading,
      purchasing: state.status == PaywallStatus.purchasing
          ? defaultTargetPlatform == TargetPlatform.iOS
                ? l10n.paywallConfirmingAppStore
                : l10n.paywallConfirmingPlay
          : null,
      restoring: state.status == PaywallStatus.restoring
          ? l10n.paywallRestoring
          : null,
      message: switch (state) {
        PaywallState(
          loadFailure: PurchaseFailure(
            reason: PurchaseFailureReason.storeUnavailable,
          ),
        ) =>
          SubscriptionMessage.unavailable(
            message: l10n.paywallUnavailable,
            actionLabel: l10n.retry,
            onAction: cubit.load,
          ),
        PaywallState(loadFailure: _?) => SubscriptionMessage.failed(
          title: l10n.paywallLoadFailedTitle,
          message: l10n.paywallLoadFailed,
          actionLabel: l10n.retry,
          onAction: cubit.load,
        ),
        // Nothing more to do here: Premium unlocks by itself once approved.
        // A paywall that cannot be closed waits for it.
        PaywallState(outcome: PaywallOutcome.pending) =>
          SubscriptionMessage.pending(
            title: l10n.paywallPendingTitle,
            message: l10n.paywallPending,
            actionLabel: cubit.closable ? l10n.paywallGotIt : null,
            onAction: cubit.closable
                ? () => _close(null, premium: false)
                : null,
          ),
        _ => null,
      },
    );
  }
}

/// What Premium looks like, on the stage: the strength card and the
/// recovery note, with sample figures.
class _Hero extends StatelessWidget {
  const _Hero();

  /// The height the card and the note need side by side; a shorter stage
  /// shows them scaled down.
  static const double _height = 230;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A picture, hidden from screen readers: it keeps its size whatever
    // the text size, and shrinks to a short stage.
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            height: math.max(constraints.maxHeight, _height),
            child: Stack(
              children: [
                const Align(
                  alignment: Alignment.topCenter,
                  child: E1rmSampleCard(),
                ),
                Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: StageNote(
                    leading: const StageIconTile(ForgeIcons.person),
                    caption: l10n.recoveryTitle,
                    text: l10n.stageRecoveryLine,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The benefits as three pictured rows, the one answering the obstacle
/// given in onboarding first and naming it ([benefitOrder]).
class _BenefitRows extends StatelessWidget {
  const _BenefitRows();

  /// The weekly sets the recovery picture's muscles are painted by.
  static const _sampleSets = <Muscle, num>{
    Muscle.pec: 16,
    Muscle.frontDelt: 12,
    Muscle.triceps: 10,
    Muscle.biceps: 6,
    Muscle.abdominal: 8,
    Muscle.quads: 18,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    final obstacle = sl<OnboardingObstacle>().value;
    final model = switch (context.watch<BodyModelCubit>().state) {
      BodyModelReady(:final model) => model,
      _ => null,
    };
    Widget icon(ForgeIconData data) =>
        ForgeIcon(data, size: 28, color: style.colors.accent);
    final order = benefitOrder(obstacle);
    return BenefitList.pictured([
      for (final (i, benefit) in order.indexed)
        (
          picture: switch (benefit) {
            PaywallBenefit.strength => const Padding(
              padding: EdgeInsets.all(Gap.sm),
              child: TrendLine(values: StageSamples.e1rmTrend),
            ),
            PaywallBenefit.progression => icon(ForgeIcons.autoAwesome),
            PaywallBenefit.recovery => switch (model) {
              final model? => StillMuscleModel(
                model: model,
                back: false,
                base: Color.lerp(
                  style.colors.surface,
                  style.colors.lineStrong,
                  0.35,
                )!,
                colors: muscleMeshColors(
                  muscleHeatColors(GwColors.of(context), _sampleSets),
                ),
                zoom: MuscleFigures.fill,
              ),
              null => icon(ForgeIcons.person),
            },
          },
          title: switch (benefit) {
            PaywallBenefit.strength => l10n.paywallBenefitStrength,
            PaywallBenefit.progression => l10n.paywallBenefitProgression,
            PaywallBenefit.recovery => l10n.paywallBenefitRecovery,
          },
          detail: switch (benefit) {
            PaywallBenefit.strength => l10n.paywallBenefitStrengthDetail,
            PaywallBenefit.progression => l10n.paywallBenefitProgressionDetail,
            PaywallBenefit.recovery => l10n.paywallBenefitRecoveryDetail,
          },
          tag: i == 0 && obstacle != null
              ? l10n.onboardingYouSaid(l10n.obstacleName(obstacle))
              : null,
        ),
    ]);
  }
}

/// The benefits as a Free / Premium table, the free programs counted from
/// the catalogue once it is read.
class _BenefitTable extends StatelessWidget {
  const _BenefitTable();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ProgramCatalogueCubit, ProgramCatalogueState>(
      bloc: sl<ProgramCatalogueCubit>(),
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.programs != current.programs,
      builder: (context, catalogue) {
        final free = catalogue.status == ProgramCatalogueStatus.ready
            ? catalogue.programs.where((program) => !program.premium).length
            : null;
        return PlanComparison(
          first: l10n.catalogueFree,
          second: l10n.cataloguePremium,
          yesLabel: l10n.paywallCompareYes,
          noLabel: l10n.paywallCompareNo,
          features: [
            (label: l10n.paywallCompareLog, first: true, second: true),
            (
              label: free == null
                  ? l10n.paywallComparePrograms
                  : l10n.paywallCompareProgramsCount(free),
              first: true,
              second: true,
            ),
            (
              label: l10n.paywallCompareAllPrograms(freeProgramLimit),
              first: false,
              second: true,
            ),
            (label: l10n.paywallCompareCharts, first: false, second: true),
            (label: l10n.paywallCompareProgression, first: false, second: true),
            (label: l10n.paywallCompareRecovery, first: false, second: true),
          ],
        );
      },
    );
  }
}
