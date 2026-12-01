import 'package:material_ui/material_ui.dart';
import 'package:forge_core/forge_core.dart';

import '../domain/premium_status.dart';
import 'premium_prompt.dart';

/// Builds with what unlocks a program's muscles beyond the three busiest:
/// the paywall, while the user is known to be without Premium; null for
/// Premium and while the status is unknown, so nothing locks then.
class MuscleVolumeLock extends StatefulWidget {
  const MuscleVolumeLock({super.key, required this.builder});

  final Widget Function(BuildContext context, VoidCallback? onUnlock) builder;

  @override
  State<MuscleVolumeLock> createState() => _MuscleVolumeLockState();
}

class _MuscleVolumeLockState extends State<MuscleVolumeLock> {
  final _status = sl<PremiumStatus>().watch();

  @override
  Widget build(BuildContext context) => StreamBuilder<bool?>(
    stream: _status,
    builder: (context, status) => widget.builder(
      context,
      status.data == false
          ? () => sl<MuscleVolumePrompt>().show(context)
          : null,
    ),
  );
}
