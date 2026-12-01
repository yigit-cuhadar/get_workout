import 'dart:async';

import 'package:forge_ui/forge_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../exercises/presentation/body_model_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/recovery.dart';
import 'recovery_cubit.dart';

/// Today's Recovery card: the front and back of the body coloured by how
/// ready each muscle is, a key, and a line naming the most fatigued muscle.
/// A tap lists every muscle by state. A free user sees it behind the
/// Premium lock; while the status or the recovery is not known only its
/// title shows.
class RecoveryCard extends StatelessWidget {
  const RecoveryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<RecoveryCubit>();
    final state = context.watch<RecoveryCubit>().state;
    final premium = context.watchPremium();
    final recovery = state.recovery;
    if (state.status == RecoveryStatus.failure) {
      return SectionCard.error(
        title: l10n.recoveryTitle,
        onTap: null,
        message: l10n.recoveryLoadFailed,
        retryLabel: l10n.retry,
        onRetry: cubit.retry,
      );
    }
    if (recovery == null || premium == PremiumStatus.unknown) {
      return SectionCard.loading(title: l10n.recoveryTitle, onTap: null);
    }
    final free = premium == PremiumStatus.free;
    return LockedContent(
      locked: free,
      title: l10n.recoveryLockedTitle,
      detail: l10n.recoveryLockedDetail,
      actionLabel: l10n.premiumGet,
      onAction: () => unawaited(context.unlockPremium(PremiumFeature.recovery)),
      child: SectionCard(
        title: l10n.recoveryTitle,
        onTap: free ? null : () => _showRecovery(context),
        child: _RecoveryContent(recovery),
      ),
    );
  }
}

Future<void> _showRecovery(BuildContext context) => showForgeBottomSheet<void>(
  context: context,
  builder: (_) => BlocProvider.value(
    value: context.read<RecoveryCubit>(),
    child: const _RecoverySheet(),
  ),
);

/// The hours until a muscle is ready, at least 1.
int _hours(Duration readyIn) => (readyIn.inMinutes / 60).round().clamp(1, 999);

extension _ReadinessColor on Readiness {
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

class _RecoveryContent extends StatelessWidget {
  const _RecoveryContent(this.recovery);
  final Recovery recovery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final worst = recovery.mostFatigued;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        Center(
          child: Semantics(
            label: l10n.recoveryModelLabel,
            excludeSemantics: true,
            child: _RecoveryModels(recovery),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Gap.md,
          runSpacing: Gap.xs,
          children: [
            for (final readiness in Readiness.values)
              _Swatch(readiness, label: readiness.label(l10n)),
          ],
        ),
        Text(
          switch (worst) {
            null => l10n.recoveryAllReady,
            MuscleRecovery(:final muscle, :final readyIn, :final readiness) =>
              readiness == Readiness.tired
                  ? l10n.recoveryLineTired(
                      l10n.muscleName(muscle),
                      _hours(readyIn),
                    )
                  : l10n.recoveryLineRecovering(
                      l10n.muscleName(muscle),
                      _hours(readyIn),
                    ),
          },
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
      ],
    );
  }
}

/// A state's colour with its [label].
class _Swatch extends StatelessWidget {
  const _Swatch(this.readiness, {required this.label});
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

/// The body's front and back side by side, each muscle in its state's
/// colour; shimmering bars until the body model loads, nothing if it
/// cannot.
class _RecoveryModels extends StatefulWidget {
  const _RecoveryModels(this.recovery);
  final Recovery recovery;

  @override
  State<_RecoveryModels> createState() => _RecoveryModelsState();
}

class _RecoveryModelsState extends State<_RecoveryModels> {
  static const _width = 100.0;
  static const _height = 190.0;
  static const _gap = 24.0;

  /// The camera's zoom at which the figure fills a [_width] × [_height]
  /// box, as the exercise page's models do.
  static const _fill = 2.0;

  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BodyModelCubit>().state;
    final colors = muscleMeshColors({
      for (final muscle in widget.recovery.muscles)
        muscle.muscle: muscle.readiness.colorIn(context),
    });
    final base = muscleModelBase(ForgeStyle.of(context).colors);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        for (final back in [false, true])
          SizedBox(
            width: _width,
            height: _height,
            child: switch (model) {
              BodyModelReady(:final model) => StillMuscleModel(
                model: model,
                back: back,
                base: base,
                colors: colors,
                zoom: _fill,
              ),
              BodyModelFailed() => const SizedBox.shrink(),
              BodyModelLoading() => const SkeletonBar(
                width: _width,
                height: _height,
              ),
            },
          ),
      ],
    );
  }
}

/// Every muscle by state, the tired first, each with when it is ready.
class _RecoverySheet extends StatelessWidget {
  const _RecoverySheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recovery = context.watch<RecoveryCubit>().state.recovery;
    if (recovery == null) return const SizedBox.shrink();
    final notReady = recovery.notReady;
    final groups = {
      Readiness.tired: [
        for (final r in notReady)
          if (r.readiness == Readiness.tired) r,
      ],
      Readiness.recovering: [
        for (final r in notReady)
          if (r.readiness == Readiness.recovering) r,
      ],
      Readiness.ready: [
        for (final r in recovery.muscles)
          if (r.readiness == Readiness.ready) r,
      ],
    };
    return ForgeBottomSheet(
      title: l10n.recoveryTitle,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Gap.sm,
          children: [
            for (final MapEntry(key: readiness, value: muscles)
                in groups.entries)
              if (muscles.isNotEmpty) ...[
                Semantics(
                  header: true,
                  child: Row(
                    spacing: Gap.sm,
                    children: [
                      _Swatch(readiness, label: readiness.label(l10n)),
                    ],
                  ),
                ),
                ListRowCard(
                  children: [
                    for (final r in muscles)
                      ListRow(
                        title: l10n.muscleName(r.muscle),
                        value: readiness == Readiness.ready
                            ? null
                            : l10n.recoveryReadyIn(_hours(r.readyIn)),
                      ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
}
