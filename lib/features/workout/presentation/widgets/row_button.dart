import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A button drawn [height] tall that takes touches in all of its place, the
/// [padding] around it included. Pressed while a value is typed it is no
/// tap outside the field: the keyboard would close and move it before the
/// finger lifts.
class RowButton extends StatefulWidget {
  const RowButton({
    super.key,
    required this.semanticLabel,
    required this.onTap,
    required this.height,
    required this.look,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius,
  });

  final String semanticLabel;

  /// Null turns it off, faded.
  final VoidCallback? onTap;
  final double height;
  final RowButtonLook look;
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// The small tile's unless given.
  final double? radius;

  @override
  State<RowButton> createState() => _RowButtonState();
}

enum RowButtonLook {
  /// The accent fill.
  primary,

  /// The sunken fill.
  secondary,

  /// The surface in a line-strong outline.
  outline,
}

class _RowButtonState extends State<RowButton> {
  bool _pressed = false;

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final enabled = widget.onTap != null;
    final pressed = _pressed && enabled;
    final fill = switch (widget.look) {
      RowButtonLook.primary =>
        pressed ? Color.lerp(colors.accent, colors.ink, 0.18) : colors.accent,
      RowButtonLook.secondary => pressed ? colors.line : colors.surfaceSunken,
      RowButtonLook.outline =>
        pressed ? Color.lerp(colors.surface, colors.ink, 0.08) : colors.surface,
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: TextFieldTapRegion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapUp: enabled ? (_) => _press(false) : null,
          onTapCancel: enabled ? () => _press(false) : null,
          child: Padding(
            padding: widget.padding,
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Opacity(
                opacity: enabled ? 1 : 0.4,
                child: Container(
                  height: widget.height,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(
                      widget.radius ?? style.radii.sm,
                    ),
                    border: widget.look == RowButtonLook.outline
                        ? Border.all(color: colors.lineStrong, width: 1.5)
                        : null,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A [RowButton]'s label with its [icon] before or [trailingIcon] after it,
/// shrunk to the button.
class RowButtonLabel extends StatelessWidget {
  const RowButtonLabel(
    this.text, {
    super.key,
    this.icon,
    this.trailingIcon,
    this.color,
    this.iconSize = 16,
    this.textStyle,
  });

  final String text;
  final ForgeIconData? icon;
  final ForgeIconData? trailingIcon;

  /// Ink unless given.
  final Color? color;
  final double iconSize;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? ForgeStyle.of(context).colors.ink;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        spacing: Gap.xs,
        children: [
          if (icon case final icon?)
            ForgeIcon(icon, size: iconSize, color: color),
          Text(
            text,
            textAlign: TextAlign.center,
            style: (textStyle ?? Theme.of(context).textTheme.titleMedium!)
                .copyWith(color: color),
          ),
          if (trailingIcon case final icon?)
            ForgeIcon(icon, size: iconSize, color: color),
        ],
      ),
    );
  }
}
