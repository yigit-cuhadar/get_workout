import 'dart:math' as math;

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import 'large_text.dart';
import 'row_button.dart';
import 'set_bubble.dart';
import 'value_box.dart';

/// A drop of a drop set in a [SetRow]: its [label] ("Drop 1") and values.
class SetRowDrop {
  const SetRowDrop({
    required this.label,
    required this.values,
    required this.onRemove,
  });

  final String label;
  final List<SetRowValue> values;
  final VoidCallback onRemove;
}

/// The texts of a [SetRow] that are the same for every set.
class SetRowLabels {
  const SetRowLabels({
    required this.log,
    required this.notDone,
    required this.options,
    required this.start,
    required this.addDrop,
    required this.removeDrop,
  });

  /// What screen readers call the check button.
  final String log;
  final String notDone;
  final String options;
  final String start;
  final String addDrop;
  final String removeDrop;
}

/// One set of an exercise as a row across its open card: its bubble, what
/// it did [last] time, its [values] and, at the end, whether it is [done].
///
/// The [open] row, the set picked or next, sits on the ground colour with
/// its values in boxes to type in. Its end is the one check button, which
/// calls [onToggle] and takes taps to the card's edge; once [done] it is
/// "Not done". A drop set's [drops] follow with "Add drop", then its [note]
/// and the [error] or, without one, the [hint] of what to do.
///
/// A closed row logs nothing: its end only calls [onSelect]. The bubble
/// opens the set's options on any row, and so does last time beside it.
///
/// A timed set has Start ([onStart]) beside its seconds, or under a weight
/// and its seconds; while its stopwatch runs [running] shows the time in
/// place of the values, with nothing to press.
///
/// Where the text is large or the card narrow, last time ([lastStacked],
/// which says so itself) goes under the values; see [SetRowHeader].
class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.last,
    required this.lastStacked,
    required this.values,
    required this.labels,
    required this.onOptions,
    required this.onSelect,
    required this.onToggle,
    this.warmup = false,
    this.done = false,
    this.open = false,
    this.divided = true,
    this.onStart,
    this.running,
    this.drops = const [],
    this.onAddDrop,
    this.note,
    this.hint,
    this.error,
  });

  final String label;

  /// What screen readers call the set ("Set 2, done").
  final String semanticLabel;
  final String last;
  final String lastStacked;
  final List<SetRowValue> values;
  final SetRowLabels labels;
  final VoidCallback onOptions;
  final VoidCallback onSelect;
  final VoidCallback onToggle;
  final bool warmup;
  final bool done;
  final bool open;

  /// A line above a closed row; not for the first one or under the open one.
  final bool divided;
  final VoidCallback? onStart;
  final String? running;
  final List<SetRowDrop> drops;
  final VoidCallback? onAddDrop;
  final String? note;
  final String? hint;
  final String? error;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _build(context, _Columns.of(context, constraints.maxWidth)),
  );

  Widget _build(BuildContext context, _Columns columns) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final onStart = done || running != null ? null : this.onStart;
    return Stack(
      children: [
        Positioned.fill(
          left: _Columns.inset,
          right: _Columns.inset,
          child: DecoratedBox(
            decoration: open
                ? BoxDecoration(
                    color: colors.ground,
                    borderRadius: BorderRadius.circular(style.radii.md),
                  )
                : BoxDecoration(
                    border: divided
                        ? Border(top: BorderSide(color: colors.line))
                        : null,
                  ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Line(
              columns: columns,
              open: open,
              lead: MediaQuery.withClampedTextScaling(
                maxScaleFactor: columns.stacked
                    ? _Columns.largestBubble
                    : double.infinity,
                child: _Bubble(
                  label: label,
                  warmup: warmup,
                  done: done,
                  open: open,
                ),
              ),
              last: columns.stacked ? lastStacked : last,
              onLead: onOptions,
              // Under the values of a closed row it is part of what they
              // open, not of the bubble.
              onLast: columns.stacked && !open ? onSelect : onOptions,
              leadLabel: '${labels.options}, $semanticLabel, $lastStacked',
              values: _values(context, columns, onStart),
              end: _end(context, columns),
            ),
            if (open && onStart != null && values.length > 1)
              Container(
                alignment: AlignmentDirectional.centerEnd,
                padding: EdgeInsetsDirectional.only(
                  start: columns.stacked ? columns.indent - columns.gap / 2 : 0,
                ),
                child: SizedBox(
                  width: columns.startWidth,
                  child: _start(
                    context,
                    columns,
                    onStart,
                    EdgeInsetsDirectional.only(
                      start: columns.gap / 2,
                      end: _Columns.edge,
                      bottom: 10,
                    ),
                  ),
                ),
              ),
            for (final drop in drops)
              _Line(
                columns: columns,
                open: open,
                lead: open
                    ? ForgeIcon(
                        ForgeIcons.close,
                        size: 18,
                        color: colors.inkMuted,
                      )
                    : null,
                last: drop.label,
                onLead: open ? drop.onRemove : onOptions,
                onLast: open ? null : onOptions,
                leadLabel: open ? '${labels.removeDrop}, ${drop.label}' : null,
                values: _ValuePair(
                  values: drop.values,
                  open: open,
                  done: done,
                  columns: columns,
                ),
                end: null,
              ),
            if (open && onAddDrop != null)
              SetRowAdd(
                label: labels.addDrop,
                onPressed: onAddDrop!,
                indent: columns.indent,
              ),
            if (open) ...[
              if (note case final note?) _message(context, columns, note),
              if (error case final error?)
                _message(context, columns, error, isError: true)
              else if (hint case final hint?)
                _message(context, columns, hint),
            ],
          ],
        ),
      ],
    );
  }

  Widget _values(
    BuildContext context,
    _Columns columns,
    VoidCallback? onStart,
  ) {
    if (running case final running?) {
      return _RunningTime(running, columns: columns);
    }
    if (!open || onStart == null || values.length > 1) {
      return _ValuePair(
        values: values,
        open: open,
        done: done,
        columns: columns,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 69,
          child: ValueBox(
            values.single,
            height: columns.boxHeight,
            padding: EdgeInsetsDirectional.only(start: columns.gap / 2, end: 3),
          ),
        ),
        Expanded(
          flex: 83,
          child: _start(
            context,
            columns,
            onStart,
            EdgeInsetsDirectional.only(start: 3, end: columns.gap / 2),
          ),
        ),
      ],
    );
  }

  Widget? _end(BuildContext context, _Columns columns) {
    if (running != null) return null;
    final colors = ForgeStyle.of(context).colors;
    final padding = EdgeInsetsDirectional.only(
      start: columns.gap / 2,
      end: _Columns.edge,
    );
    if (!open) {
      return Semantics(
        button: true,
        label: semanticLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Padding(
            padding: padding,
            child: Center(
              child: done
                  ? ForgeIcon(
                      ForgeIcons.check,
                      size: 20,
                      weight: 2.6,
                      color: colors.success,
                    )
                  : null,
            ),
          ),
        ),
      );
    }
    if (done) {
      return RowButton(
        semanticLabel: '${labels.notDone}, $semanticLabel',
        onTap: onToggle,
        height: columns.logHeight,
        look: RowButtonLook.outline,
        padding: padding,
        radius: ForgeStyle.of(context).radii.md,
        child: RowButtonLabel(
          // Two short lines where the words allow it.
          labels.notDone.replaceFirst(' ', '\n'),
          textStyle: Theme.of(context).textTheme.labelLarge!
              .copyWith(fontSize: 13, height: 1.2),
        ),
      );
    }
    return RowButton(
      semanticLabel: '${labels.log}, $semanticLabel',
      onTap: onToggle,
      height: columns.logHeight,
      look: RowButtonLook.primary,
      padding: padding,
      radius: ForgeStyle.of(context).radii.md,
      child: ForgeIcon(
        ForgeIcons.check,
        size: 24,
        weight: 2.8,
        color: colors.onAccent,
      ),
    );
  }

  Widget _start(
    BuildContext context,
    _Columns columns,
    VoidCallback onStart,
    EdgeInsetsGeometry padding,
  ) => RowButton(
    semanticLabel: '${labels.start}, $semanticLabel',
    onTap: onStart,
    height: columns.boxHeight,
    look: RowButtonLook.outline,
    padding: padding,
    child: RowButtonLabel(
      labels.start,
      icon: ForgeIcons.playArrow,
      iconSize: 15,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
  );

  Widget _message(
    BuildContext context,
    _Columns columns,
    String text, {
    bool isError = false,
  }) => Padding(
    padding: EdgeInsetsDirectional.only(
      start: columns.indent,
      end: _Columns.edge,
      bottom: 10,
    ),
    child: isError
        ? StepperFieldError(text)
        : Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

/// The columns' names over the [SetRow]s: last time and each value. Nothing
/// where the rows stack, as they then say last time themselves.
class SetRowHeader extends StatelessWidget {
  const SetRowHeader({super.key, required this.last, required this.values});

  final String last;
  final List<String> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = _Columns.of(context, constraints.maxWidth);
      if (columns.stacked) return const SizedBox.shrink();
      final style = Theme.of(context).textTheme.labelMedium!.copyWith(
        fontWeight: FontWeight.w400,
        color: ForgeStyle.of(context).colors.inkMuted,
      );
      Widget name(String text, double width) => SizedBox(
        width: width,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, maxLines: 1, style: style),
          ),
        ),
      );
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: Row(
          children: [
            SizedBox(width: columns.indent),
            Expanded(
              child: Text(
                last,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            SizedBox(width: columns.gap),
            if (values.length == 1)
              name(values.single, columns.valuesWidth)
            else ...[
              name(values.first, columns.weight),
              SizedBox(width: columns.gap * 2 + _Columns.times),
              name(values.last, columns.count),
            ],
            SizedBox(width: columns.gap + columns.log + _Columns.edge),
          ],
        ),
      );
    },
  );
}

/// The name of a round over its rows in a superset or circuit.
class SetRoundLabel extends StatelessWidget {
  const SetRoundLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(_Columns.edge, 10, _Columns.edge, 2),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// A "+" action across the card: add a set under the rows, with a line
/// above it when [divided], or a drop [indent]ed under a set's drops.
class SetRowAdd extends StatelessWidget {
  const SetRowAdd({
    super.key,
    required this.label,
    required this.onPressed,
    this.divided = false,
    this.indent = _Columns.edge + Gap.xs,
  });

  final String label;
  final VoidCallback onPressed;
  final bool divided;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (divided)
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: _Columns.inset),
                color: colors.line,
              ),
            Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: EdgeInsetsDirectional.only(
                start: indent,
                end: _Columns.edge,
              ),
              child: Row(
                spacing: Gap.sm,
                children: [
                  ForgeIcon(ForgeIcons.add, size: 18, color: colors.ink),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The widths and heights the rows of one card share, for its width and the
/// text size.
class _Columns {
  const _Columns._({
    required this.scale,
    required this.bubble,
    required this.log,
    required this.gap,
    this.weight = 0,
    required this.count,
    this.stacked = false,
  });

  factory _Columns.of(BuildContext context, double width) {
    final scale = textScaleOf(context);
    if (!isLargeText(context)) {
      for (final (weight, count, log, gap) in const [
        (72.0, 48.0, 68.0, 8.0),
        (64.0, 44.0, 60.0, 6.0),
      ]) {
        final columns = _Columns._(
          scale: scale,
          bubble: SetBubble.sizeOf(context, small: true),
          weight: weight,
          count: count,
          log: log,
          gap: gap,
        );
        final beside =
            columns.indent + columns.valuesWidth + 2 * gap + log + edge;
        if (width - beside >= _leastLast * scale) return columns;
      }
    }
    const log = 68.0;
    const gap = 8.0;
    // The bubble leaves the room to the values.
    final bubble = SetBubble.smallDiameter * scale.clamp(1, largestBubble);
    final values = width - (edge + bubble + 4 * gap + times + log + edge);
    return _Columns._(
      scale: scale,
      bubble: bubble,
      log: log,
      gap: gap,
      count: math.min(48 * math.max(1, scale), 0.42 * values),
      stacked: true,
    );
  }

  static const _leastLast = 54.0;

  /// How much a bubble grows with the text where the rows are [stacked].
  static const largestBubble = 1.5;

  /// From the card's edge to a row's lines and the open row's fill.
  static const double inset = 8;

  /// From the card's edge to what a row holds; touches reach the edge.
  static const double edge = 16;

  /// The "×".
  static const double times = 8;

  final double scale;
  final double bubble;
  final double log;
  final double gap;

  /// Not set where the rows are [stacked]: it takes what is left.
  final double weight;
  final double count;

  /// Last time under the values.
  final bool stacked;

  double get valuesWidth => weight + count + times + 2 * gap;

  /// From the card's edge to last time, where the messages start too.
  double get indent => edge + bubble + gap;

  /// Start under two values: from the first value to the end.
  double get startWidth =>
      stacked ? double.infinity : gap / 2 + valuesWidth + gap + log + edge;

  double get boxHeight => math.max(46, 35 * scale);
  double get logHeight => stacked ? math.max(48, 42 * scale) : 48;
  double get lastHeight => 20 * scale;

  double rowHeight({required bool open}) => stacked
      ? open
            ? boxHeight + lastHeight + 20
            : 44 * scale + 8
      : open
      ? math.max(60, boxHeight + 14)
      : math.max(52, 34 * scale);
}

/// The columns of one row: the [lead], [last] time, the [values], the [end].
class _Line extends StatelessWidget {
  const _Line({
    required this.columns,
    required this.open,
    required this.lead,
    required this.last,
    required this.onLead,
    required this.onLast,
    required this.leadLabel,
    required this.values,
    required this.end,
  });

  final _Columns columns;
  final bool open;
  final Widget? lead;
  final String last;
  final VoidCallback onLead;
  final VoidCallback? onLast;

  /// Says what a tap on the lead does and [last]; null where another line
  /// of the set says it.
  final String? leadLabel;
  final Widget values;

  /// Takes its padding to the card's edge into its touch area; null leaves
  /// the place empty.
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    Widget leadZone = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onLead,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: _Columns.edge,
          end: columns.gap / 2,
        ),
        child: SizedBox(
          width: columns.bubble,
          child: Center(child: lead),
        ),
      ),
    );
    leadZone = leadLabel == null
        ? ExcludeSemantics(child: leadZone)
        : Semantics(
            button: true,
            label: leadLabel,
            onTap: onLead,
            excludeSemantics: true,
            child: leadZone,
          );
    final lastZone = ExcludeSemantics(
      excluding: leadLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onLast,
        excludeFromSemantics: true,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: columns.gap / 2,
            end: columns.gap / 2,
            bottom: !columns.stacked
                ? 0
                : open
                ? 8
                : Gap.xs,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                last,
                maxLines: 1,
                style: style.data.copyWith(
                  fontSize: columns.stacked ? 13 : 14.5,
                  color: style.colors.inkMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      height: columns.rowHeight(open: open),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          leadZone,
          if (columns.stacked)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: values),
                  SizedBox(
                    height: columns.lastHeight + (open ? 8 : Gap.xs),
                    child: lastZone,
                  ),
                ],
              ),
            )
          else ...[
            Expanded(child: lastZone),
            SizedBox(width: columns.valuesWidth + columns.gap, child: values),
          ],
          SizedBox(
            width: columns.gap / 2 + columns.log + _Columns.edge,
            // Pressed while a value is typed, it is no tap outside the box:
            // the keyboard would close and move it before the finger lifts.
            child: TextFieldTapRegion(child: end ?? const SizedBox.shrink()),
          ),
        ],
      ),
    );
  }
}

/// A set's bubble, with the menu's dots under the [open] row's.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.label,
    required this.warmup,
    required this.done,
    required this.open,
  });

  final String label;
  final bool warmup;
  final bool done;
  final bool open;

  static const double _dots = 18;

  @override
  Widget build(BuildContext context) {
    final bubble = SetBubble(
      label: label,
      semanticLabel: label,
      onTap: null,
      small: true,
      done: done,
      selected: open && !done,
      warmup: warmup,
    );
    if (!open) return bubble;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        bubble,
        // The icon's empty top and bottom take no room.
        SizedBox(
          height: _dots / 2,
          child: OverflowBox(
            maxHeight: _dots,
            child: ForgeIcon(
              ForgeIcons.moreHoriz,
              size: _dots,
              weight: 2.4,
              color: ForgeStyle.of(context).colors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// One value across its columns, or two with "×" between them. Each takes
/// touches to halfway to its neighbours.
class _ValuePair extends StatelessWidget {
  const _ValuePair({
    required this.values,
    required this.open,
    required this.done,
    required this.columns,
  });

  final List<SetRowValue> values;
  final bool open;
  final bool done;
  final _Columns columns;

  @override
  Widget build(BuildContext context) {
    final half = columns.gap / 2;
    Widget value(SetRowValue value, {Widget? after}) {
      final padding = EdgeInsetsDirectional.only(
        start: half,
        end: after == null ? half : 0,
      );
      return open
          ? ValueBox(
              value,
              height: columns.boxHeight,
              padding: padding,
              after: after,
            )
          : _ValueText(value, done: done, padding: padding, after: after);
    }

    if (values.length == 1) return value(values.single);
    final style = ForgeStyle.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: value(
            values.first,
            after: ExcludeSemantics(
              child: SizedBox(
                width: columns.gap + _Columns.times + half,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '×',
                      style: style.data.copyWith(
                        fontSize: 14.5,
                        color: style.colors.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: columns.count + columns.gap, child: value(values.last)),
      ],
    );
  }
}

/// A value of a closed row; a tap opens the row to type it.
class _ValueText extends StatelessWidget {
  const _ValueText(
    this.value, {
    required this.done,
    required this.padding,
    required this.after,
  });

  final SetRowValue value;
  final bool done;
  final EdgeInsetsGeometry padding;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final l10n = AppLocalizations.of(context);
    // Tapped while another value is typed, it takes the typing over without
    // the keyboard closing.
    return TextFieldTapRegion(
      child: Semantics(
        button: true,
        label: [?value.spoken(l10n), value.name ?? value.unit].join(' '),
        onTap: value.onOpen,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: value.onOpen,
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value.shown(l10n) ?? '—',
                        maxLines: 1,
                        style: style.data.copyWith(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: done
                              ? FontWeight.w600
                              : value.value == null
                              ? FontWeight.w400
                              : FontWeight.w500,
                          color: value.value == null
                              ? style.colors.inkMuted
                              : style.colors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                ?after,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The time of the set's running stopwatch across the value columns.
class _RunningTime extends StatelessWidget {
  const _RunningTime(this.time, {required this.columns});

  final String time;
  final _Columns columns;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return Center(
      child: Container(
        height: columns.boxHeight,
        margin: EdgeInsets.symmetric(horizontal: columns.gap / 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: style.colors.surfaceSunken,
          borderRadius: BorderRadius.circular(style.radii.sm),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            time,
            style: style.mono.copyWith(
              fontSize: 21,
              height: 28 / 21,
              letterSpacing: -0.8,
              color: style.colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
