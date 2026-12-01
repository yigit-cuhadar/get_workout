import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../core/widgets/program_volume_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../domain/program.dart';
import '../domain/program_volume.dart';
import 'program_text.dart';

/// A program's weekly sets as a [ProgramVolumeCard] once its exercises are
/// known, the card's loading and error forms before; a tap opens the full
/// list through [onOpen]. [onUnlock], for a free user, locks the muscles
/// beyond the three busiest. Each day counts [daysAWeek] of its index times
/// (see `ProgramListState.daysAWeek`), or once without it.
class ProgramVolumeSection extends StatelessWidget {
  const ProgramVolumeSection({
    super.key,
    required this.program,
    this.daysAWeek,
    required this.onOpen,
    this.onUnlock,
  });

  final Program program;
  final Map<int, int>? daysAWeek;
  final VoidCallback onOpen;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final open = onOpen;
    final catalogue = context.watch<ExerciseCatalogueCubit>();
    SectionCard failed(VoidCallback retry) => SectionCard.error(
      title: l10n.programVolumeTitle,
      onTap: open,
      message: l10n.programVolumeLoadFailed,
      retryLabel: l10n.retry,
      onRetry: retry,
    );
    return switch (catalogue.state) {
      CatalogueFailed() => failed(catalogue.retry),
      CatalogueReady(:final exercises) => () {
        final volume = programVolume(program, {
          for (final exercise in exercises) exercise.id: exercise,
        }, timesAWeek: daysAWeek);
        return ProgramVolumeCard(
          sets: volume.splits,
          total: volume.total,
          basis: l10n.volumeBasis(program, daysAWeek),
          onTap: open,
          onUnlock: onUnlock,
        );
      }(),
      _ => SectionCard.loading(title: l10n.programVolumeTitle, onTap: open),
    };
  }
}
