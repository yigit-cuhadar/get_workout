import 'package:forge_core/forge_core.dart';

import '../../exercises/domain/muscle_volume.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../programs/domain/calendar_date.dart';
import '../../workout/domain/workout.dart';

/// The main and secondary muscles of an exercise.
typedef ExerciseMuscles = ({List<Muscle> main, List<Muscle> secondary});

/// The reference band of weekly sets per muscle (SPEC.md, "Volume"). It
/// judges any week of any user, so it does not depend on their level.
abstract final class VolumeRange {
  static const min = 10;
  static const max = 20;
}

/// Where a muscle's weekly sets fall against [VolumeRange], both ends
/// inside.
enum VolumeZone {
  below,
  within,
  above;

  static VolumeZone of(double sets) => sets < VolumeRange.min
      ? below
      : sets > VolumeRange.max
      ? above
      : within;
}

/// One exercise of one finished workout that has working sets.
class VolumeEntry extends Equatable {
  const VolumeEntry({
    required this.workoutId,
    required this.workoutName,
    required this.startedAt,
    required this.exerciseId,
    required this.exerciseName,
    required this.sets,
    required this.muscles,
  });

  final String workoutId;
  final String workoutName;
  final DateTime startedAt;
  final String exerciseId;

  /// As stored with the workout.
  final String exerciseName;

  /// Done sets that are not warm-ups; a drop set is one.
  final int sets;
  final ExerciseMuscles muscles;

  /// What [sets] give each muscle, main and assisting apart.
  Map<Muscle, MuscleSets> get split =>
      muscleSets(main: muscles.main, secondary: muscles.secondary, sets: sets);

  /// What [sets] give each muscle, counted.
  Map<Muscle, double> get perMuscle => countedSets(split);

  @override
  List<Object?> get props => [
    workoutId,
    workoutName,
    startedAt,
    exerciseId,
    exerciseName,
    sets,
    muscles.main,
    muscles.secondary,
  ];
}

/// What one [VolumeEntry] gave one muscle.
typedef VolumeContribution = ({VolumeEntry entry, double sets});

/// The working sets of one week, which starts on local date [start].
class WeekVolume extends Equatable {
  WeekVolume(this.start, this.entries)
    : splits = {
        for (final MapEntry(:key, :value) in _total(entries).entries)
          if (value.total > 0) key: value,
      };

  final CalendarDate start;

  /// Oldest first.
  final List<VolumeEntry> entries;

  /// Weekly sets per muscle, main and assisting apart; a muscle without
  /// any is missing.
  final Map<Muscle, MuscleSets> splits;

  /// Weekly counted sets per muscle; a muscle without any is missing.
  Map<Muscle, double> get sets => countedSets(splits);

  /// What [muscle] got, main and assisting apart.
  MuscleSets splitOf(Muscle muscle) => splits[muscle] ?? const MuscleSets();

  /// The week's last day.
  CalendarDate get end => start.addDays(DateTime.daysPerWeek - 1);

  double setsOf(Muscle muscle) => splitOf(muscle).total;

  /// The working sets done, each once, whatever muscles it gave sets.
  int get totalSets => entries.fold(0, (total, entry) => total + entry.sets);

  /// Every muscle, most sets first; ties in vocabulary order.
  List<Muscle> get musclesBySets => [...Muscle.values]
    ..sort((a, b) {
      final bySets = setsOf(b).compareTo(setsOf(a));
      return bySets != 0 ? bySets : a.index.compareTo(b.index);
    });

  /// How many trained muscles fall in each [VolumeZone]; an untrained one
  /// counts in none.
  Map<VolumeZone, int> get zoneCounts => {
    for (final zone in VolumeZone.values)
      zone: sets.values.where((value) => VolumeZone.of(value) == zone).length,
  };

  /// The entries that gave [muscle] sets, oldest first.
  List<VolumeContribution> contributionsTo(Muscle muscle) => [
    for (final entry in entries)
      if (entry.perMuscle[muscle] case final sets? when sets > 0)
        (entry: entry, sets: sets),
  ];

  static Map<Muscle, MuscleSets> _total(List<VolumeEntry> entries) {
    final total = <Muscle, MuscleSets>{};
    for (final entry in entries) {
      addMuscleSets(total, entry.split);
    }
    return total;
  }

  @override
  List<Object?> get props => [start, entries];
}

/// The weeks a trend shows.
const trendWeeks = 12;

/// The [count] weeks from the one starting on [first], oldest first, empty
/// ones included. A workout belongs to the week of the local date it
/// started, like a program day. Only done sets that are not warm-ups
/// count.
///
/// An exercise's muscles are its current ones in [muscles] (the library,
/// custom exercises included), else, for one no longer there, those
/// stored with the workout.
List<WeekVolume> volumeWeeks(
  List<Workout> workouts, {
  required CalendarDate first,
  required int count,
  required Map<String, ExerciseMuscles> muscles,
}) {
  final byWeek = {
    for (var i = 0; i < count; i++)
      first.addDays(DateTime.daysPerWeek * i): <VolumeEntry>[],
  };
  final sorted = [...workouts]
    ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  for (final workout in sorted) {
    final week = workout.startDate.startOfWeek(first.weekday);
    final entries = byWeek[week];
    if (entries == null) continue;
    for (final exercise in workout.exercises) {
      final sets = workingSets(exercise);
      if (sets == 0) continue;
      entries.add(
        VolumeEntry(
          workoutId: workout.id,
          workoutName: workout.name,
          startedAt: workout.startedAt,
          exerciseId: exercise.exerciseId,
          exerciseName: exercise.name,
          sets: sets,
          muscles:
              muscles[exercise.exerciseId] ??
              (
                main: exercise.mainMuscles,
                secondary: exercise.secondaryMuscles,
              ),
        ),
      );
    }
  }
  return [
    for (final MapEntry(:key, :value) in byWeek.entries) WeekVolume(key, value),
  ];
}

/// The sets of [exercise] that count towards volume.
int workingSets(WorkoutExercise exercise) =>
    exercise.sets.where((set) => set.done && !set.isWarmup).length;
