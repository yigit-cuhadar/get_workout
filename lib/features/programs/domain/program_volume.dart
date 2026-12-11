import 'package:forge_core/forge_core.dart';

import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/muscle_volume.dart';
import '../../exercises/domain/vocabulary.dart';
import 'program.dart';

/// What a week of a program gives each muscle.
class ProgramVolume extends Equatable {
  const ProgramVolume({required this.splits, required this.total});

  /// Per muscle, counted as done workouts are (see [muscleSets]), main and
  /// assisting sets apart.
  final Map<Muscle, MuscleSets> splits;

  /// Per muscle, the counted sets.
  Map<Muscle, double> get sets => countedSets(splits);

  /// The program's working sets of a week.
  final int total;

  /// Every muscle with its weekly sets, the busiest first, ties and the
  /// untrained ones (0) in vocabulary order.
  List<({Muscle muscle, MuscleSets sets})> get ranked =>
      [
        for (final muscle in Muscle.values)
          (muscle: muscle, sets: splits[muscle] ?? const MuscleSets()),
      ]..sort((a, b) {
        final bySets = b.sets.total.compareTo(a.sets.total);
        return bySets != 0 ? bySets : a.muscle.index.compareTo(b.muscle.index);
      });

  @override
  List<Object?> get props => [splits, total];
}

/// [program]'s weekly volume, its exercises looked up in [exercises] by id;
/// an exercise no longer there still counts in [ProgramVolume.total] but
/// gives no muscle sets. Each day counts [timesAWeek] of its index times (0
/// when missing), or once without it.
ProgramVolume programVolume(
  Program program,
  Map<String, Exercise> exercises, {
  Map<int, int>? timesAWeek,
}) {
  final sets = <Muscle, MuscleSets>{};
  var total = 0;
  for (final (index, day) in program.days.indexed) {
    final times = timesAWeek == null ? 1 : timesAWeek[index] ?? 0;
    if (times == 0) continue;
    for (final item in day.items) {
      total += item.sets * times;
      final exercise = exercises[item.exerciseId];
      if (exercise == null) continue;
      addMuscleSets(
        sets,
        muscleSets(
          main: exercise.mainMuscles,
          secondary: exercise.secondaryMuscles,
          sets: item.sets * times,
        ),
      );
    }
  }
  return ProgramVolume(splits: sets, total: total);
}

/// How many times a week each of a program's [dayCount] days is done by
/// [schedule] (see `ActiveProgram.schedule`), by day index; a day on no
/// weekday is 0. A day index past the program's days counts as the day
/// it falls on in turn, as `ProgramSchedule` reads it.
Map<int, int> timesAWeek(Map<int, int> schedule, int dayCount) => {
  for (var index = 0; index < dayCount; index++)
    index: schedule.values.where((day) => day % dayCount == index).length,
};

/// The muscles a week of [volume] trains, busiest first: [main] those an
/// exercise works as a main muscle, [secondary] those only assisting.
({List<Muscle> main, List<Muscle> secondary}) workedMuscles(
  ProgramVolume volume,
) {
  final ranked = volume.ranked;
  return (
    main: [
      for (final (:muscle, :sets) in ranked)
        if (sets.main > 0) muscle,
    ],
    secondary: [
      for (final (:muscle, :sets) in ranked)
        if (sets.main == 0 && sets.assisting > 0) muscle,
    ],
  );
}
