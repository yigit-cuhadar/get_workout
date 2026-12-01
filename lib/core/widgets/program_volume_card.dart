import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../features/exercises/domain/muscle_volume.dart';
import '../../features/exercises/domain/vocabulary.dart';
import '../../features/volume/presentation/volume_charts.dart';
import '../../features/volume/presentation/volume_text.dart';
import '../../l10n/app_localizations.dart';
import 'volume_band.dart';

/// How a program spreads its weekly [sets] per muscle: the busiest of the
/// major muscles, in [_majors] order, as full-width VolumeBands (small
/// muscles such as traps, which indirect sets can put on top, stay on the
/// full list), under the title with the program's [total] sets and a
/// chevron, and a muted line saying how the days were counted, [basis]. A
/// tap opens the full list, with the body model, through [onTap]. With
/// [onUnlock] (a free user) the muscles the full list locks (all but the
/// three busiest of the program) sit behind a lock whose action calls it.
class ProgramVolumeCard extends StatelessWidget {
  const ProgramVolumeCard({
    super.key,
    required this.sets,
    required this.total,
    required this.basis,
    required this.onTap,
    this.onUnlock,
  });

  final Map<Muscle, MuscleSets> sets;

  /// The working sets of a week of the program.
  final int total;

  /// How the days of a week were counted, such as "Each day once a week".
  final String basis;
  final VoidCallback onTap;
  final VoidCallback? onUnlock;

  /// The busiest major muscles shown.
  static const _shown = 5;

  /// The muscles the card may show, in the order it shows them.
  static const _majors = [
    Muscle.pec,
    Muscle.lat,
    Muscle.frontDelt,
    Muscle.midDelt,
    Muscle.rearDelt,
    Muscle.quads,
    Muscle.hamstring,
    Muscle.glute,
  ];

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final counted = countedSets(sets);
    final scale = volumeScale(counted.values);
    final onUnlock = this.onUnlock;
    final busiest =
        ([
              for (final muscle in _majors)
                if ((counted[muscle] ?? 0) > 0) MapEntry(muscle, sets[muscle]!),
            ]..sort((a, b) {
              final bySets = b.value.total.compareTo(a.value.total);
              return bySets != 0
                  ? bySets
                  : _majors.indexOf(a.key).compareTo(_majors.indexOf(b.key));
            }))
            .take(_shown)
            .toList()
          ..sort(
            (a, b) => _majors.indexOf(a.key).compareTo(_majors.indexOf(b.key)),
          );
    final locked = onUnlock == null ? const <Muscle>{} : lockedMuscles(counted);
    final split = (
      open: [
        for (final entry in busiest)
          if (!locked.contains(entry.key)) entry,
      ],
      locked: [
        for (final entry in busiest)
          if (locked.contains(entry.key)) entry,
      ],
    );
    Widget band(MapEntry<Muscle, MuscleSets> entry) =>
        VolumeBand(muscle: entry.key, sets: entry.value, scale: scale);
    return Material(
      color: style.colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(style.radii.lg),
        side: style.cardBorder == 0
            ? BorderSide.none
            : BorderSide(color: style.colors.line, width: style.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Gap.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.programVolumeTitle,
                          style: text.titleMedium,
                        ),
                      ),
                      Text(
                        l10n.setsText(total.toDouble()),
                        style: style.figures.copyWith(
                          color: style.colors.inkMuted,
                        ),
                      ),
                      ForgeIcon(
                        ForgeIcons.chevronRight,
                        size: 18,
                        color: style.colors.inkMuted,
                      ),
                    ],
                  ),
                  Text(basis, style: text.bodySmall),
                ],
              ),
              for (final entry in split.open) band(entry),
              if (onUnlock != null && split.locked.isNotEmpty)
                LockedContent(
                  locked: true,
                  title: l10n.volumeLockedMusclesTitle,
                  detail: l10n.volumeLockedMusclesDetail,
                  actionLabel: l10n.premiumGet,
                  onAction: onUnlock,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Gap.sm,
                    children: [for (final entry in split.locked) band(entry)],
                  ),
                ),
              if (busiest.any((entry) => entry.value.assisting > 0))
                const SetsKey(),
            ],
          ),
        ),
      ),
    );
  }
}
