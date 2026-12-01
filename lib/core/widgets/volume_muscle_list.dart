import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../features/exercises/domain/muscle_volume.dart';
import '../../features/exercises/domain/vocabulary.dart';
import '../../features/volume/domain/weekly_volume.dart';
import '../../features/volume/presentation/volume_charts.dart';
import '../../features/volume/presentation/volume_text.dart';
import '../../l10n/app_localizations.dart';
import 'volume_band.dart';

/// Each muscle's weekly [muscles] sets as a band against the reference,
/// in the order given, in the Sets per muscle card with their [total] and
/// what the band means; a band opens its muscle through [onOpen], when
/// given, and the line says so. With [onUnlock] (a free user) only the three
/// most trained muscles stay open and the rest sit behind a lock whose
/// action calls it.
class VolumeMuscleList extends StatelessWidget {
  const VolumeMuscleList({
    super.key,
    required this.muscles,
    required this.total,
    this.onOpen,
    this.onUnlock,
  });

  final List<({Muscle muscle, MuscleSets sets})> muscles;
  final int total;
  final ValueChanged<Muscle>? onOpen;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = volumeScale(muscles.map((m) => m.sets.total));
    final onOpen = this.onOpen;
    final onUnlock = this.onUnlock;
    final split = onUnlock == null
        ? (open: muscles, locked: const <({Muscle muscle, MuscleSets sets})>[])
        : splitFreeMuscles(muscles, (muscle) => muscle.sets.total);
    Widget band(({Muscle muscle, MuscleSets sets}) m) => InkWell(
      onTap: onOpen == null ? null : () => onOpen(m.muscle),
      child: VolumeBand(muscle: m.muscle, sets: m.sets, scale: scale),
    );
    return SectionCard(
      title: l10n.volumeSetsPerMuscle,
      detail: l10n.volumeTotal(l10n.wholeNumber(total)),
      onTap: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final muscle in split.open) band(muscle),
          if (onUnlock != null && split.locked.isNotEmpty)
            LockedContent(
              locked: true,
              title: l10n.volumeLockedMusclesTitle,
              detail: l10n.volumeLockedMusclesDetail,
              actionLabel: l10n.premiumGet,
              onAction: onUnlock,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [for (final muscle in split.locked) band(muscle)],
              ),
            ),
          if (muscles.any((m) => m.sets.assisting > 0)) const SetsKey(),
          Text(
            onOpen == null
                ? l10n.volumeTarget(VolumeRange.min, VolumeRange.max)
                : l10n.volumeFootnote(VolumeRange.min, VolumeRange.max),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
