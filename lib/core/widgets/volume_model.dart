import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../app/theme.dart';
import '../../features/exercises/domain/vocabulary.dart';
import '../../features/exercises/presentation/body_model_cubit.dart';
import '../../features/settings/domain/user_settings.dart';
import '../../features/settings/presentation/once_tip.dart';
import '../../l10n/app_localizations.dart';
import 'muscle_heat.dart';
import 'muscle_model.dart';

/// The model in its card with each trained muscle of [sets] in the heat
/// scale's colour (an untrained one keeps the body's colour), what it does
/// and the scale under it. Tapping a muscle calls [onOpen]; without it the
/// model only turns, and its hint says so. Before the body model loads,
/// and while [sets] are unknown (no [semanticLabel]), it shimmers.
class VolumeModel extends StatefulWidget {
  const VolumeModel({
    super.key,
    required this.sets,
    this.semanticLabel,
    this.onOpen,
  });

  final Map<Muscle, double> sets;
  final String? semanticLabel;
  final ValueChanged<Muscle>? onOpen;

  @override
  State<VolumeModel> createState() => _VolumeModelState();
}

class _VolumeModelState extends State<VolumeModel> {
  /// Share of the screen height the card takes, leaving the bars in view.
  static const _heightRatio = 0.45;

  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sets = widget.sets;
    final label = widget.semanticLabel;
    final model = context.watch<BodyModelCubit>().state;
    // One model, turned by dragging, shows the front and the back.
    final turn = SizedBox(
      height: MediaQuery.sizeOf(context).height * _heightRatio,
      child: switch (model) {
        BodyModelFailed() => MuscleModel.failed(
          message: l10n.muscleModelTryAgain,
          onRetry: context.read<BodyModelCubit>().load,
        ),
        BodyModelReady(:final model) when label != null => MuscleModel(
          model: model,
          colors: muscleHeatColors(GwColors.of(context), sets),
          sides: false,
          onOpen: widget.onOpen,
          semanticLabel: label,
          footer: const MuscleHeatLegend(),
        ),
        _ => const MuscleModel.loading(
          sides: false,
          footer: SkeletonBar(widthFactor: 0.6, height: 8),
        ),
      },
    );
    // How the model turns, and what a tap does, once.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        if (model is BodyModelReady && label != null)
          OnceTip(
            Tip.volumeModel,
            widget.onOpen == null
                ? l10n.volumeModelTurnHint
                : l10n.tipVolumeModel,
          ),
        turn,
      ],
    );
  }
}
