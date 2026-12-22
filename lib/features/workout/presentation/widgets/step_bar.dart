import 'dart:math' as math;

import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import 'large_text.dart';
import 'rest_panel.dart';
import 'row_button.dart';

/// The rest shown while a value is typed: its [time] left and how much of
/// it has passed ([progress], 0 to 1).
class StepBarRest {
  const StepBarRest({required this.time, required this.progress});

  final String time;
  final double progress;
}

/// The set's other value: its [label] and moving the typing there
/// ([onPressed]). A value before the typed one is [back].
class StepBarOther {
  const StepBarOther({
    required this.label,
    required this.onPressed,
    this.back = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool back;
}

/// The bar over the number keyboard while a value of a set is typed: one
/// [step] down or up, kept within [min] and [max], from the [value] or,
/// without one, the [hint]; the [other] value of the set; and [log], which
/// is [logLabel]. A running [rest] is its top line and its time.
///
/// Presses leave the keyboard open. Large text or a narrow screen gives the
/// bar two lines.
class StepBar extends StatelessWidget {
  const StepBar({
    super.key,
    required this.value,
    required this.hint,
    required this.step,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.logLabel,
    required this.onLog,
    this.other,
    this.rest,
  });

  final double? value;
  final double? hint;
  final double step;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String logLabel;
  final VoidCallback onLog;

  /// Null for a set of one value.
  final StepBarOther? other;
  final StepBarRest? rest;

  static const double _height = 46;
  static const double _gap = 8;
  static const double _logWidth = 84;
  static const double _stepWidth = 68;
  static const double _otherWidth = 66;
  static const double _timeWidth = 34;
  static const double _side = 10;
  static const double _oneLineFrom = 375;

  double _moved(int direction) {
    final next = double.parse(
      ((value ?? hint ?? min) + direction * step).toStringAsFixed(10),
    );
    return next.clamp(min, max);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _build(context, constraints.maxWidth),
  );

  Widget _build(BuildContext context, double width) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final l10n = AppLocalizations.of(context);
    final other = this.other;
    final rest = this.rest;
    final height = math.max(_height, 35 * textScaleOf(context));
    final amount = (NumberFormat.decimalPattern(
      l10n.localeName,
    )..maximumFractionDigits = 2).format(step);

    Widget stepButton(int direction) {
      final to = _moved(direction);
      final up = direction > 0;
      return RowButton(
        semanticLabel: '${up ? '+' : '−'}$amount',
        onTap: to == value ? null : () => onChanged(to),
        height: height,
        look: RowButtonLook.secondary,
        child: RowButtonLabel(
          amount,
          icon: up ? ForgeIcons.add : ForgeIcons.remove,
        ),
      );
    }

    final otherButton = other == null
        ? null
        : RowButton(
            semanticLabel: other.label,
            onTap: other.onPressed,
            height: height,
            look: RowButtonLook.secondary,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: RowButtonLabel(
                other.label,
                icon: other.back ? ForgeIcons.chevronLeft : null,
                trailingIcon: other.back ? null : ForgeIcons.chevronRight,
              ),
            ),
          );
    final time = rest == null
        ? const SizedBox.shrink()
        : Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rest.time,
                style: style.data.copyWith(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
            ),
          );
    final log = RowButton(
      semanticLabel: logLabel,
      onTap: onLog,
      height: height,
      look: RowButtonLook.primary,
      child: RowButtonLabel(
        logLabel,
        icon: ForgeIcons.check,
        iconSize: 18,
        color: colors.onAccent,
      ),
    );

    final twoLines = isLargeText(context) || width < _oneLineFrom;
    // What the other value may take, the time keeping its place.
    final otherWidth =
        width -
        2 * _side -
        2 * _stepWidth -
        _logWidth -
        4 * _gap -
        (rest == null ? 0 : _timeWidth);
    return TextFieldTapRegion(
      child: ColoredBox(
        color: colors.surfaceBar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rest == null)
              ColoredBox(color: colors.line, child: const SizedBox(height: 1))
            else
              RestTrack(progress: rest.progress),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _side,
                vertical: 7,
              ),
              child: twoLines
                  ? Column(
                      spacing: _gap,
                      children: [
                        Row(
                          spacing: _gap,
                          children: [
                            Expanded(child: stepButton(-1)),
                            Expanded(child: stepButton(1)),
                            if (otherButton != null)
                              Expanded(child: otherButton),
                          ],
                        ),
                        Row(
                          spacing: _gap,
                          children: [
                            if (rest != null) Expanded(flex: 5, child: time),
                            Expanded(flex: 7, child: log),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      spacing: _gap,
                      children: [
                        SizedBox(width: _stepWidth, child: stepButton(-1)),
                        SizedBox(width: _stepWidth, child: stepButton(1)),
                        Expanded(child: time),
                        if (otherButton != null)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: _otherWidth,
                              maxWidth: math.max(_otherWidth, otherWidth),
                            ),
                            child: IntrinsicWidth(child: otherButton),
                          ),
                        SizedBox(width: _logWidth, child: log),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
