import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The rest's 4px line, filled in accent to [progress] (0 to 1) on
/// surface-sunken.
class RestTrack extends StatelessWidget {
  const RestTrack({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    const radius = BorderRadius.all(Radius.circular(2));
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: radius,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: progress.clamp(0.0, 1.0),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: colors.accent, borderRadius: radius),
        ),
      ),
    );
  }
}
