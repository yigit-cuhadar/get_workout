import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/grouping.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/rest.dart';
import '../domain/workout.dart';
import 'widgets/set_table.dart';
import 'workout_text.dart';

/// The tables of [exercises] in order, each superset or circuit together in
/// a [SetTableGroup] headed "Superset A · 3 rounds". [table] builds
/// exercise `index`'s table with its group letter (A1; null outside a
/// group).
List<Widget> exerciseSetTables(
  AppLocalizations l10n,
  List<WorkoutExercise> exercises,
  Widget Function(int index, String? group) table,
) => [
  for (final (start, end) in groupBlocks(exercises))
    if (end - start == 1)
      table(start, null)
    else
      SetTableGroup(
        title: l10n.setTableGroup(
          l10n.groupLabel(exercises[start].group!, end - start),
          groupRounds(exercises, start),
        ),
        tables: [
          for (var i = start; i < end; i++)
            table(i, groupItemLabel(exercises, i)),
        ],
      ),
];

/// An exercise as logged, as a [SetTable]: its [group] letter, name (the
/// catalogue's, else the one stored with it), logging type (when not
/// weight and reps), note and set count over a row per set, the sets at
/// [records] tagged, each drop on its own row under its set. With
/// [onToggle] it opens and closes.
class ExerciseSetTable extends StatelessWidget {
  const ExerciseSetTable({
    super.key,
    required this.exercise,
    required this.group,
    this.records = const {},
    this.open = true,
    this.onToggle,
  });

  final WorkoutExercise exercise;
  final String? group;

  /// The indexes of the sets holding a record.
  final Set<int> records;
  final bool open;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select(
      (SettingsCubit cubit) => cubit.state.settings,
    );
    final unit = settings.weightUnit;
    final type = exercise.loggingType;
    final catalogue = context.watch<ExerciseCatalogueCubit>().state;
    final known = catalogue is CatalogueReady
        ? catalogue.exercises
              .where((e) => e.id == exercise.exerciseId)
              .firstOrNull
        : null;
    return SetTable(
      name: known?.localized(context).name ?? exercise.name,
      group: group,
      type: type == LoggingType.weightReps ? null : l10n.loggingTypeName(type),
      note: exercise.note,
      // The figures above count working sets, so the count says how many
      // of these rows are warm-ups rather than leaving the two to differ.
      count: [
        l10n.historySetCount(exercise.sets.length),
        if (exercise.sets.where((s) => s.type == SetType.warmup).length
            case final warmups when warmups > 0)
          l10n.historyWarmupCount(warmups),
      ].join(l10n.partSeparator),
      open: open,
      onToggle: onToggle,
      rows: [
        for (final (i, set) in exercise.sets.indexed)
          SetTableRow(
            label: l10n.setLabel(exercise, i),
            values: l10n.setWithUnitText(set, type, unit),
            effort: l10n.effortText(set, settings.effortScale),
            record: records.contains(i),
            note: set.note,
            drops: [
              for (final drop in set.drops)
                l10n.setWithUnitText(
                  WorkoutSet(weightKg: drop.weightKg, reps: drop.reps),
                  type,
                  unit,
                ),
            ],
          ),
      ],
    );
  }
}
