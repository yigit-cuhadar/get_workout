import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/muscle_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/body_model_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/recovery.dart';
import 'readiness_style.dart';
import 'recovery_cubit.dart';
import 'recovery_lock.dart';

/// Every muscle's recovery: the rotatable body model coloured ready,
/// recovering or tired with its key, then the muscles by state with when
/// each is ready. A free user sees the model behind the Premium lock and
/// no list; while the status or the recovery is not known it shimmers.
class RecoveryPage extends StatelessWidget {
  const RecoveryPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RecoveryCubit>(),
    child: const _RecoveryView(),
  );
}

class _RecoveryView extends StatefulWidget {
  const _RecoveryView();

  @override
  State<_RecoveryView> createState() => _RecoveryViewState();
}

class _RecoveryViewState extends State<_RecoveryView> {
  late final AppLifecycleListener _lifecycle;

  /// The fatigue moves with the clock, so it is read again on resume.
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: context.read<RecoveryCubit>().refreshNow,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<RecoveryCubit>();
    final state = context.watch<RecoveryCubit>().state;
    final premium = context.watchPremium();
    final recovery = state.recovery;
    final Widget body;
    if (state.status == RecoveryStatus.failure) {
      body = ErrorView(
        title: l10n.recoveryLoadFailed,
        message: l10n.loadFailedDetail,
        retryLabel: l10n.retry,
        onRetry: cubit.retry,
      );
    } else if (recovery == null || premium == PremiumStatus.unknown) {
      body = const _Loading();
    } else {
      body = _Content(recovery, free: premium == PremiumStatus.free);
    }
    return Scaffold(
      appBar: ForgeAppBar(title: l10n.recoveryTitle),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.md),
          children: [body],
        ),
      ),
    );
  }
}

/// Share of the screen height the model takes, leaving the list in view.
double _modelHeight(BuildContext context) =>
    MediaQuery.sizeOf(context).height * 0.45;

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Gap.md,
    children: [
      SizedBox(
        height: _modelHeight(context),
        child: const MuscleModel.loading(footer: ReadinessKey()),
      ),
      const SkeletonBar(widthFactor: 1, height: 160, radius: Gap.sm),
    ],
  );
}

class _Content extends StatefulWidget {
  const _Content(this.recovery, {required this.free});
  final Recovery recovery;
  final bool free;

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recovery = widget.recovery;
    final model = context.watch<BodyModelCubit>().state;
    // A tap on a muscle opens nothing: the list under the model already
    // gives each muscle's time, so the model only turns.
    final figure = SizedBox(
      height: _modelHeight(context),
      child: switch (model) {
        BodyModelFailed() => MuscleModel.failed(
          message: l10n.muscleModelTryAgain,
          onRetry: context.read<BodyModelCubit>().load,
        ),
        BodyModelReady(:final model) => MuscleModel(
          model: model,
          colors: {
            for (final muscle in recovery.muscles)
              muscle.muscle: muscle.readiness.colorIn(context),
          },
          semanticLabel: l10n.recoveryModelLabel,
          footer: const ReadinessKey(),
          frame: (viewer) => RecoveryLock(locked: widget.free, child: viewer),
        ),
        BodyModelLoading() => const MuscleModel.loading(footer: ReadinessKey()),
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.md,
      children: [
        figure,
        if (!widget.free && recovery.mostFatigued == null)
          Text(
            l10n.recoveryAllReady,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        if (!widget.free) _MuscleList(recovery),
      ],
    );
  }
}

/// Every muscle by state, the tired first, each with when it is ready.
class _MuscleList extends StatelessWidget {
  const _MuscleList(this.recovery);
  final Recovery recovery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        for (final MapEntry(key: readiness, value: muscles) in groups.entries)
          if (muscles.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Row(
                children: [
                  ReadinessSwatch(readiness, label: readiness.label(l10n)),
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
                        : l10n.recoveryReadyIn(recoveryHours(r.readyIn)),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}
