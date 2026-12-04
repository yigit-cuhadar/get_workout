import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A card's big figure: [value] at 34/38 semibold, its [unit] after it at
/// 15 medium in ink-muted.
class UnitFigure extends StatelessWidget {
  const UnitFigure(this.value, {super.key, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return Text.rich(
      TextSpan(
        text: value,
        children: [
          TextSpan(
            text: ' $unit',
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
              color: style.colors.inkMuted,
            ),
          ),
        ],
      ),
      style: style.dataLg.copyWith(
        fontSize: 34,
        height: 38 / 34,
        letterSpacing: -0.68,
        color: style.colors.ink,
      ),
    );
  }
}
