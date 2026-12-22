import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'large_text.dart';
import 'rest_panel.dart';

/// The bar at the bottom of the workout page, over the list: the
/// [progress] (0 to 1) of what counts as its top line, or a plain line,
/// then its [child]. It is one of [RestBar], [StopwatchBar] and
/// [FinishBar]; with nothing to show the page has no bar.
class _Bar extends StatelessWidget {
  const _Bar({required this.child, this.progress});

  final Widget child;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    return ColoredBox(
      color: colors.surfaceBar,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (progress case final progress?)
            RestTrack(progress: progress)
          else
            ColoredBox(color: colors.line, child: const SizedBox(height: 1)),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, Gap.sm, 14, Gap.sm),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// A [time], shrunk to three fifths of the bar, beside a [title] in ink over
/// a muted [detail] of up to [detailLines].
class _TimeLine extends StatelessWidget {
  const _TimeLine({
    required this.time,
    required this.size,
    required this.title,
    required this.detail,
    this.detailLines = 1,
    this.faded = false,
  });

  final String time;
  final double size;
  final String title;
  final String detail;
  final int detailLines;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final lineStyle = Theme.of(context).textTheme.bodySmall!;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time,
                style: style.dataLg.copyWith(
                  fontSize: size,
                  height: 1,
                  letterSpacing: -0.02 * size,
                  color: faded ? style.colors.inkMuted : null,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: lineStyle.copyWith(
                    fontWeight: FontWeight.w600,
                    color: style.colors.ink,
                  ),
                ),
                Text(
                  detail,
                  maxLines: detailLines,
                  overflow: TextOverflow.ellipsis,
                  style: lineStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The running rest: the [time] left, large, the [next] set with its
/// [values], more time ([onAddTime]) and [onSkip]. Large text or a narrow
/// screen puts the buttons under them. [RestBar.over] is the moment it
/// ends, without buttons on a full line.
class RestBar extends StatelessWidget {
  const RestBar({
    super.key,
    required this.time,
    required this.progress,
    required this.next,
    required this.values,
    required String this.addTimeLabel,
    required VoidCallback this.onAddTime,
    required String this.skipLabel,
    required VoidCallback this.onSkip,
  });

  /// [over] ("Rest over") stands where the next set was, which goes under
  /// it.
  const RestBar.over({
    super.key,
    required this.time,
    required String over,
    required String next,
  }) : progress = 1,
       next = over,
       values = next,
       addTimeLabel = null,
       onAddTime = null,
       skipLabel = null,
       onSkip = null;

  final String time;
  final double progress;
  final String next;
  final String values;
  final String? addTimeLabel;
  final VoidCallback? onAddTime;
  final String? skipLabel;
  final VoidCallback? onSkip;

  static const double _oneLineFrom = 360;

  @override
  Widget build(BuildContext context) => _Bar(
    progress: progress,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final what = _TimeLine(
          time: time,
          size: 30,
          title: next,
          detail: values,
        );
        final buttons = [
          for (final (label, onPressed) in [
            (addTimeLabel, onAddTime),
            (skipLabel, onSkip),
          ])
            if (label != null)
              ForgeButton(
                label: label,
                onPressed: onPressed,
                variant: ForgeButtonVariant.secondary,
              ),
        ];
        // As wide as the page, which the bar's padding narrows.
        final width = constraints.maxWidth + 28;
        if (buttons.isNotEmpty &&
            (isLargeText(context) || width < _oneLineFrom)) {
          return Column(
            spacing: Gap.xs,
            children: [
              what,
              Row(
                spacing: Gap.sm,
                children: [for (final b in buttons) Expanded(child: b)],
              ),
            ],
          );
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ForgeTheme.tapMin),
          child: Row(
            spacing: 10,
            children: [
              Expanded(child: what),
              if (buttons.isNotEmpty) Row(spacing: Gap.sm, children: buttons),
            ],
          ),
        );
      },
    ),
  );
}

/// The running stopwatch of a timed set: its [time], read from across the
/// room and faded while [paused], its [status] over which set it is and its
/// goal ([detail]), then Pause, which is Resume while paused
/// ([pauseLabel]), and Stop. [progress] is towards the goal, null without
/// one.
class StopwatchBar extends StatelessWidget {
  const StopwatchBar({
    super.key,
    required this.time,
    required this.status,
    required this.detail,
    required this.progress,
    required this.paused,
    required this.pauseLabel,
    required this.onPause,
    required this.stopLabel,
    required this.onStop,
  });

  final String time;
  final String status;
  final String detail;
  final double? progress;
  final bool paused;
  final String pauseLabel;
  final VoidCallback onPause;
  final String stopLabel;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return _Bar(
      progress: progress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _TimeLine(
            time: time,
            size: 52,
            title: status,
            detail: detail,
            detailLines: 2,
            faded: paused,
          ),
          Row(
            spacing: Gap.sm,
            children: [
              Expanded(
                child: ForgeButton(
                  label: pauseLabel,
                  onPressed: onPause,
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

/// Every set is done: Finish workout.
class FinishBar extends StatelessWidget {
  const FinishBar({super.key, required this.label, required this.onFinish});

  final String label;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => _Bar(
    child: ForgeButton(
      label: label,
      onPressed: onFinish,
      size: ForgeButtonSize.large,
    ),
  );
}
