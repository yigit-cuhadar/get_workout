import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import 'exercise_motion_view.dart';

/// The Movement/Muscles switch at the top start of the exercise page's
/// stage, as wide as its labels need and clear of the motion's buttons at
/// the end. Goes in the stage's overlays.
class StageSwitch extends StatelessWidget {
  const StageSwitch({super.key, required this.moving, required this.onChanged});

  final bool moving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PositionedDirectional(
      top: Gap.sm,
      start: Gap.md,
      end: ExerciseMotionView.controlsWidth + Gap.sm,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: IntrinsicWidth(
          child: ForgeSegmentedControl<bool>(
            segments: [
              ForgeSegment(value: true, label: l10n.motionTab),
              ForgeSegment(value: false, label: l10n.musclesTab),
            ],
            selected: moving,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
