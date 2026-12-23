import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ltr_figure.dart';
import '../../../../l10n/app_localizations.dart';
import 'typed_number.dart';

/// One value of a [SetRow] or [SetRowDrop], a weight or a count.
class SetRowValue {
  const SetRowValue({
    required this.value,
    required this.unit,
    required this.onChanged,
    this.hint,
    this.decimal = false,
    this.signed = false,
    this.name,
    this.missing = false,
    this.invalid = false,
    this.focusNode,
    this.onOpen,
  });

  final double? value;

  /// Shown faded while there is no [value].
  final double? hint;

  /// An empty [missing] box shows it.
  final String unit;

  /// What screen readers call the value; the [unit] unless given.
  final String? name;

  /// What was typed, null once the box is empty; a [value] that stays then
  /// shows faded, and whole again when the typing ends.
  final ValueChanged<double?> onChanged;
  final bool decimal;

  /// Marks a value above zero with "+", as for a load added to the body.
  final bool signed;

  /// Nothing to go by yet: the empty box is an outline.
  final bool missing;

  /// Rings the box in danger; the row's error says what to do.
  final bool invalid;

  /// Typing in the box of an open row holds this node's focus.
  final FocusNode? focusNode;

  /// A tap on the value while its row is closed.
  final VoidCallback? onOpen;

  /// The value, else the hint, in the locale's digits; null with neither.
  String? shown(AppLocalizations l10n) {
    final value = this.value ?? hint;
    if (value == null) return null;
    final text = (NumberFormat.decimalPattern(
      l10n.localeName,
    )..maximumFractionDigits = 2).format(value);
    return signed && value > 0 ? l10n.ltrFigure('+$text') : text;
  }

  /// [shown] to a screen reader, which cannot see that a hint is faded.
  String? spoken(AppLocalizations l10n) => switch (shown(l10n)) {
    final shown? when value == null => l10n.workoutValueSuggested(shown),
    final shown => shown,
  };
}

/// A value of the open row in a box to type in; a tap in its whole zone
/// starts it. What is typed replaces the value, and a value changed from
/// outside meanwhile, as by the step bar, shows in the box and is replaced
/// in the same way.
class ValueBox extends StatefulWidget {
  const ValueBox(
    this.value, {
    super.key,
    required this.height,
    required this.padding,
    this.after,
  });

  final SetRowValue value;
  final double height;
  final EdgeInsetsGeometry padding;
  final Widget? after;

  @override
  State<ValueBox> createState() => _ValueBoxState();
}

class _ValueBoxState extends State<ValueBox> {
  FocusNode? _ownFocus;
  final _controller = TextEditingController();
  bool _typing = false;

  /// Until the page has taken in what was typed: a value that comes back
  /// changed then answers the typing and leaves its text alone.
  bool _entered = false;

  /// A weight typed in pounds comes back from kilos a hair off.
  static const _sameWithin = 0.05;

  FocusNode get _focus => widget.value.focusNode ?? (_ownFocus ??= FocusNode());

  double? get _typed => typedNumber(_controller.text);

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    // The row may open with the focus already asked for.
    if (_focus.hasFocus) {
      _typing = true;
      _showValue();
    }
  }

  @override
  void didUpdateWidget(ValueBox old) {
    super.didUpdateWidget(old);
    final before = old.value.focusNode;
    if (before != widget.value.focusNode) {
      (before ?? _ownFocus)?.removeListener(_focusChanged);
      _ownFocus?.dispose();
      _ownFocus = null;
      _focus.addListener(_focusChanged);
      if (_typing != _focus.hasFocus) {
        _typing = _focus.hasFocus;
        _showValue();
      }
    }
    final value = widget.value.value;
    if (!_typing || _entered || value == null || value == old.value.value) {
      return;
    }
    final typed = _typed;
    if (typed == null || (typed - value).abs() > _sameWithin) _showValue();
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _ownFocus?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_typing == _focus.hasFocus) return;
    setState(() => _typing = _focus.hasFocus);
    _showValue();
  }

  void _changed() {
    _entered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _entered = false);
    widget.value.onChanged(_typed);
  }

  /// The value selected whole while typing, nothing otherwise.
  void _showValue() {
    final value = widget.value.value;
    final text = !_typing || value == null
        ? ''
        : NumberFormat('0.##', 'en').format(value);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final value = widget.value;
    final hintStyle = style.mono.copyWith(
      fontSize: 21,
      height: 28 / 21,
      // Closed up, a right-to-left text loses its end: the marks around the
      // sign count as letters.
      letterSpacing: value.signed ? 0 : -0.8,
      color: colors.inkMuted,
    );
    final valueStyle = hintStyle.copyWith(
      fontWeight: FontWeight.w500,
      color: colors.ink,
    );
    final missing = value.missing && value.value == null && !_typing;
    final ring = value.invalid
        ? (colors.danger, 2.0)
        : _typing
        ? (colors.accent, 2.0)
        : missing
        ? (colors.lineStrong, 1.5)
        : null;
    final l10n = AppLocalizations.of(context);
    final shown = value.shown(l10n);
    final radius = BorderRadius.circular(style.radii.sm);
    // The field stays built so that focus can reach it from outside; it
    // shows only while typing, in place of the value.
    final content = Stack(
      alignment: Alignment.center,
      children: [
        if (!_typing)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              shown ?? (missing ? value.unit : '—'),
              maxLines: 1,
              style: shown == null && missing
                  ? Theme.of(context).textTheme.bodyLarge!
                        .copyWith(color: colors.inkMuted)
                  : value.value == null
                  ? hintStyle
                  : valueStyle,
            ),
          ),
        Opacity(
          opacity: _typing ? 1 : 0,
          child: IgnorePointer(
            ignoring: !_typing,
            child: ExcludeSemantics(
              excluding: !_typing,
              // A long value shrinks to the box like the text it replaces.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: IntrinsicWidth(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: (_) => _changed(),
                    inputFormatters: [
                      TypedNumberFormatter(decimal: value.decimal),
                    ],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: value.decimal,
                    ),
                    textAlign: TextAlign.center,
                    style: valueStyle,
                    // Collapsed alone keeps the theme's borders, fill and padding.
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: _typing ? shown : null,
                      hintStyle: hintStyle,
                    ),
                    cursorWidth: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final box = Container(
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
      decoration: BoxDecoration(
        color: missing ? colors.surface : colors.surfaceSunken,
        borderRadius: radius,
      ),
      // Always set: adding it when the typing starts would rebuild the
      // field under it and close the keyboard the tap just opened.
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: ring == null
            ? const Border()
            : Border.all(color: ring.$1, width: ring.$2),
      ),
      child: content,
    );
    // One field to screen readers, also while it is typed in.
    return MergeSemantics(
      child: Semantics(
        textField: true,
        label: value.name ?? value.unit,
        value: _typing ? null : value.spoken(l10n),
        onTap: _typing ? null : _focus.requestFocus,
        // A tap here while another box is typed in moves the typing here
        // without the keyboard closing.
        child: TextFieldTapRegion(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _typing ? null : _focus.requestFocus,
            child: Padding(
              padding: widget.padding,
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(excluding: !_typing, child: box),
                  ),
                  ?widget.after,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
