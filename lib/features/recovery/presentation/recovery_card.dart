import 'package:forge_ui/forge_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/body_model_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/recovery.dart';
import 'readiness_style.dart';
import 'recovery_cubit.dart';
import 'recovery_lock.dart';

/// Today's Recovery card: the front and back of the body coloured by how
/// ready each muscle is, a key, and a line naming the most fatigued muscle.
/// A tap opens the Recovery page. A free user sees the models behind the
/// Premium lock and a line that names no muscle; while the status or the
/// recovery is not known only its title shows.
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
    return SectionCard(
      title: l10n.recoveryTitle,
      onTap: () => context.go(Routes.recovery),
      child: _RecoveryContent(recovery, free: free),
    );
  }
}

class _RecoveryContent extends StatelessWidget {
  const _RecoveryContent(this.recovery, {required this.free});
  final Recovery recovery;
  final bool free;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final worst = recovery.mostFatigued;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        Semantics(
          label: l10n.recoveryModelLabel,
          excludeSemantics: true,
          child: RecoveryLock(locked: free, child: _RecoveryModels(recovery)),
        ),
        const ReadinessKey(),
        // Locked, the overlay already says what the map is; a second line
        // under the key would say it again.
        if (!free)
          Text(
            switch (worst) {
              null => l10n.recoveryAllReady,
              MuscleRecovery(:final muscle, :final readyIn, :final readiness) =>
                readiness == Readiness.tired
                    ? l10n.recoveryLineTired(
                        l10n.muscleName(muscle),
                        recoveryHours(readyIn),
                      )
                    : l10n.recoveryLineRecovering(
                        l10n.muscleName(muscle),
                        recoveryHours(readyIn),
                      ),
            },
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
      ],
    );
  }
}

/// The body's front and back side by side, each filling its half of the
/// card as the exercise page's figures do and each muscle in its state's
/// colour; shimmering until the body model loads, nothing if it cannot.
class _RecoveryModels extends StatefulWidget {
  const _RecoveryModels(this.recovery);
  final Recovery recovery;

  @override
  State<_RecoveryModels> createState() => _RecoveryModelsState();
}

class _RecoveryModelsState extends State<_RecoveryModels> {
  static const _gap = 28.0;

  /// The pair takes this much of the card's width, so the card leaves the
  /// rows under it on the first screen; the figures and the gap between
  /// them shrink together.
  static const _widthFactor = 0.86;

  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BodyModelCubit>().state;
    if (model is BodyModelFailed) return const SizedBox.shrink();
    final colors = muscleMeshColors({
      for (final muscle in widget.recovery.muscles)
        muscle.muscle: muscle.readiness.colorIn(context),
    });
    final base = muscleModelBase(ForgeStyle.of(context).colors);
    return FractionallySizedBox(
      widthFactor: _widthFactor,
      child: Row(
        spacing: _gap,
        children: [
          for (final back in [false, true])
            Expanded(
              child: AspectRatio(
                aspectRatio: 1 / MuscleFigures.aspect,
                child: switch (model) {
                  BodyModelReady(:final model) => StillMuscleModel(
                    model: model,
                    back: back,
                    base: base,
                    colors: colors,
                    zoom: MuscleFigures.fill,
                  ),
                  _ => const FittedBox(
                    child: SkeletonBar(width: 170, height: 330),
                  ),
                },
              ),
            ),
        ],
      ),
    );
  }
}
