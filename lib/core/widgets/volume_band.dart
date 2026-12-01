import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../app/theme.dart';
import '../../features/exercises/domain/muscle_volume.dart';
import '../../features/exercises/domain/vocabulary.dart';
import '../../features/exercises/presentation/vocabulary_labels.dart';
import '../../features/volume/domain/weekly_volume.dart';
import '../../features/volume/presentation/volume_text.dart';
import '../../l10n/app_localizations.dart';

/// A [muscle]'s weekly [sets] as a Forge BandBar on a track up to
/// [scale] sets, ticked at the [VolumeRange] ends: below it in
/// band-below, in it in band-in, above it in band-over; none muted. The
/// bar's length is the counted total; with assisting sets it is two-toned,
/// the main sets in the full colour and half the assisting ones lighter,
/// and the label tells them apart ("7 sets · 3 + 8 assisting"). Explain
/// the tones with a [SetsKey].
class VolumeBand extends StatelessWidget {
  const VolumeBand({
    super.key,
    required this.muscle,
    required this.sets,
    required this.scale,
  });

  final Muscle muscle;
  final MuscleSets sets;

  /// The sets the full track stands for; bars of one list share it
  /// (`volumeScale`).
  final double scale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final band = GwColors.of(context);
    final total = sets.total;
    return BandBar(
      label: l10n.muscleName(muscle),
      valueLabel: sets.assisting > 0
          ? l10n.volumeSetsAssisting(
              l10n.setsText(total),
              l10n.wholeNumber(sets.main.round()),
              l10n.wholeNumber(sets.assisting.round()),
            )
          : l10n.setsText(total),
      value: total / scale,
      solid: sets.assisting > 0 ? sets.main / scale : null,
      muted: total == 0,
      low: VolumeRange.min / scale,
      high: VolumeRange.max / scale,
      fills: BandBarFills(
        below: band.bandBelow,
        within: band.bandIn,
        above: band.bandOver,
      ),
    );
  }
}

/// What the two tones of a [VolumeBand] mean: main sets dark, assisting
/// ones light, whatever band the bars are in.
class SetsKey extends StatelessWidget {
  const SetsKey({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = ForgeStyle.of(context).colors.inkMuted;
    return ColorKey(
      entries: [
        ColorKeyEntry(color, l10n.volumeKeyMain),
        ColorKeyEntry(
          color.withValues(alpha: BandBar.lightOpacity),
          l10n.volumeKeyAssisting,
        ),
      ],
    );
  }
}
