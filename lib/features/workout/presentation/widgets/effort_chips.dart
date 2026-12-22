import 'dart:ui' show SemanticsRole;

import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'effort_question.dart';
import 'large_text.dart';

/// One answer of [EffortChips]: "Hard", meaning "1 left".
typedef EffortChip = ({String label, String meaning});

/// The steps of an effort scale side by side, the chosen one in accent. A
/// tap chooses, or on the chosen one clears it (null). A scale of more than
/// five takes two lines, large text three to a line; the chips of all lines
/// are one size.
class EffortChips extends StatelessWidget {
  const EffortChips({
    super.key,
    required this.chips,
    required this.selected,
    required this.onSelected,
  });

  final List<EffortChip> chips;

  /// The chosen one's index, or null.
  final int? selected;
  final ValueChanged<int?> onSelected;

  static const double _gap = 5;

  @override
  Widget build(BuildContext context) {
    final columns = isLargeText(context)
        ? 3
        : chips.length > 5
        ? (chips.length / 2).ceil()
        : chips.length;
    return Semantics(
      container: true,
      role: SemanticsRole.radioGroup,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          for (var start = 0; start < chips.length; start += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [
                  for (var i = start; i < start + columns; i++)
                    Expanded(
                      child: i < chips.length
                          ? _chip(context, i)
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, int index) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final chosen = index == selected;
    final ink = chosen ? colors.onAccent : colors.ink;
    Widget line(String text, TextStyle style) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, style: style),
    );
    final chip = chips[index];
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: chosen,
      label: '${chip.label}, ${chip.meaning}',
      onTap: () => onSelected(chosen ? null : index),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(chosen ? null : index),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.all(Gap.xs),
          decoration: BoxDecoration(
            color: chosen ? colors.accent : colors.surfaceSunken,
            borderRadius: BorderRadius.circular(style.radii.sm),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              line(
                chip.label,
                text.bodySmall!.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              line(
                chip.meaning,
                text.labelSmall!.copyWith(
                  fontWeight: FontWeight.w400,
                  color: chosen ? ink.withValues(alpha: 0.8) : colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One set asked about in an [EffortAsk]: its [chips] under a [line] that
/// says which set it is, null where there is only one.
class EffortAskSet {
  const EffortAskSet({required this.chips, this.line});

  final EffortChips chips;
  final String? line;
}

/// How hard a set was: the [question] with its help, then the chips of each
/// of the [sets], the exercises of a superset together.
class EffortAsk extends StatelessWidget {
  const EffortAsk({
    super.key,
    required this.question,
    required this.onHelp,
    required this.sets,
  });

  final String question;
  final VoidCallback onHelp;
  final List<EffortAskSet> sets;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(question, style: text.labelLarge)),
            EffortHelpButton(onPressed: onHelp),
          ],
        ),
        for (final (i, set) in sets.indexed) ...[
          if (set.line case final line?)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10, bottom: 6),
              child: Text(line, style: text.bodySmall),
            ),
          set.chips,
        ],
      ],
    );
  }
}
