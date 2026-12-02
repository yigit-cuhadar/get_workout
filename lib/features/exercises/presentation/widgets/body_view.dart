import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/widgets/muscle_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/domain/user_settings.dart';
import '../../../settings/presentation/settings_cubit.dart';
import '../../domain/exercise_tips.dart';
import '../../domain/vocabulary.dart';
import '../body_model_cubit.dart';

/// Opens the exercise list for [muscle] above the page of [context], unless
/// a page already covers it: a second tap, or a slide ending, while the
/// list is coming in or open opens nothing more.
void openMuscleList(BuildContext context, Muscle muscle) {
  if (ModalRoute.isCurrentOf(context) ?? true) {
    context.push(Routes.exerciseListOf(muscle));
  }
}

/// The body model: tap a muscle, or press and slide across muscles, to open
/// the exercise list filtered to it. Under it, until dismissed or a muscle
/// is opened, a tip says so.
///
/// On each of the first [muscleHintLimit] openings the model sweeps its
/// muscles once, head to toe, lighting each for [_sweepStep]; it says that
/// a muscle can be tapped and does nothing else. A tap stops it.
class BodyView extends StatefulWidget {
  const BodyView({super.key});

  @override
  State<BodyView> createState() => _BodyViewState();
}

class _BodyViewState extends State<BodyView> {
  /// Head to toe, front then back, as the pair is drawn.
  static const _sweep = [
    Muscle.trap,
    Muscle.frontDelt,
    Muscle.midDelt,
    Muscle.pec,
    Muscle.biceps,
    Muscle.triceps,
    Muscle.lat,
    Muscle.forearm,
    Muscle.abdominal,
    Muscle.erector,
    Muscle.glute,
    Muscle.quads,
    Muscle.hamstring,
    Muscle.calf,
  ];
  static const _sweepStep = Duration(milliseconds: 50);

  Timer? _timer;
  int _at = -1;
  bool _swept = false;

  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Runs the sweep once and counts it, so it stops after three openings.
  void _startSweep(SettingsCubit settings) {
    if (_swept) return;
    _swept = true;
    final plays = settings.state.settings.muscleHintPlays;
    unawaited(
      settings.update(
        settings.state.settings.copyWith(muscleHintPlays: plays + 1),
      ),
    );
    setState(() => _at = 0);
    _timer = Timer.periodic(_sweepStep, (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        _at++;
        if (_at >= _sweep.length) _stopSweep();
      });
    });
  }

  void _stopSweep() {
    _timer?.cancel();
    _timer = null;
    _at = -1;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.read<SettingsCubit>();
    final tipDue = muscleModelTipDue(
      context.select(
        (SettingsCubit cubit) =>
            cubit.state.loaded ? cubit.state.settings.seenTips : null,
      ),
    );
    final hintDue = context.select(
      (SettingsCubit cubit) =>
          cubit.state.loaded &&
          cubit.state.settings.muscleHintPlays < muscleHintLimit,
    );
    final lit = _at >= 0 && _at < _sweep.length ? _sweep[_at] : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
      child: BlocBuilder<BodyModelCubit, BodyModelState>(
        builder: (context, state) {
          if (state is BodyModelReady && hintDue && !_swept) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => mounted ? _startSweep(settings) : null,
            );
          }
          return switch (state) {
            BodyModelLoading() => const MuscleModel.loading(),
            BodyModelFailed() => MuscleModel.failed(
              message: l10n.muscleModelSearchStillWorks,
              onRetry: context.read<BodyModelCubit>().load,
            ),
            BodyModelReady(:final model) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.sm,
              children: [
                Expanded(
                  child: MuscleModel(
                    model: model,
                    colors: lit == null
                        ? const {}
                        : {lit: GwColors.of(context).heatHigh},
                    onOpen: (muscle) {
                      setState(_stopSweep);
                      settings.tipSeen(Tip.muscleModel);
                      openMuscleList(context, muscle);
                    },
                    semanticLabel: l10n.libraryModelLabel,
                  ),
                ),
                if (tipDue)
                  TipBanner(
                    message: l10n.tipMuscleModel,
                    dismissLabel: l10n.tipDismiss,
                    onDismiss: () => settings.tipSeen(Tip.muscleModel),
                  ),
              ],
            ),
          };
        },
      ),
    );
  }
}
