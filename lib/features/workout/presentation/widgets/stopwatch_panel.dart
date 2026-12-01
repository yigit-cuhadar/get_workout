import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import 'set_panel.dart';

/// The bottom set panel while a timed set's stopwatch runs: which set it
/// is ([title]) with its [details] (last time, goal) and the ⋯ menu, the
/// [time] large in mono with what it is doing ([status]) under it, then
/// Pause, which is Resume while [paused], and Stop.
class StopwatchPanel extends StatelessWidget {
  const StopwatchPanel({
    super.key,
    required this.title,
    required this.details,
    required this.time,
    required this.status,
    required this.paused,
    required this.pauseLabel,
    required this.resumeLabel,
    required this.stopLabel,
    required this.optionsLabel,
    required this.onPauseResume,
    required this.onStop,
    required this.onOptions,
  });

  final String title;
  final String? details;
  final String time;
  final String status;
  final bool paused;
  final String pauseLabel;
  final String resumeLabel;
  final String stopLabel;
  final String optionsLabel;
  final VoidCallback onPauseResume;
  final VoidCallback onStop;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    return Padding(
      padding: SetPanel.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (details case final details?)
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: style.data.copyWith(color: colors.inkMuted),
                      ),
                  ],
                ),
              ),
              TapBandIconButton(
                width: ForgeIconButton.iconSize,
                height: ForgeIconButton.iconSize,
                button: ForgeIconButton(
                  icon: ForgeIcons.moreHoriz,
                  label: optionsLabel,
                  onPressed: onOptions,
                ),
              ),
            ],
          ),
          Column(
            spacing: 4,
            children: [
              Text(
                time,
                style: style.dataLg.copyWith(
                  fontSize: 56,
                  height: 1,
                  fontWeight: FontWeight.w500,
                  color: paused ? colors.inkMuted : colors.ink,
                ),
              ),
              Text(
                status,
                style: Theme.of(context).textTheme.bodySmall!
                    .copyWith(color: colors.inkMuted),
              ),
            ],
          ),
          Row(
            spacing: Gap.sm,
            children: [
              Expanded(
                child: ForgeButton(
                  label: paused ? resumeLabel : pauseLabel,
                  onPressed: onPauseResume,
                  variant: ForgeButtonVariant.secondary,
                  size: ForgeButtonSize.large,
                ),
              ),
              Expanded(
                child: ForgeButton(
                  label: stopLabel,
                  onPressed: onStop,
                  leadingIcon: ForgeIcons.stopCircle,
                  size: ForgeButtonSize.large,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
