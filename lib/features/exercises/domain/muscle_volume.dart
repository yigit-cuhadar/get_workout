import 'package:forge_core/forge_core.dart';

import 'vocabulary.dart';

/// What working sets gave one muscle: [main] sets where it is a main muscle
/// and [assisting] sets where it is a secondary one. The [total] counts
/// the first whole and the second at half (SPEC.md, "Volume").
class MuscleSets extends Equatable {
  const MuscleSets({this.main = 0, this.assisting = 0});

  /// How much of an assisting set counts.
  static const assistingShare = 0.5;

  final double main;
  final double assisting;

  /// The counted sets: [main] plus half of [assisting].
  double get total => main + assisting * assistingShare;

  /// The part of [total] the assisting sets gave.
  double get assistingTotal => assisting * assistingShare;

  MuscleSets operator +(MuscleSets other) => MuscleSets(
    main: main + other.main,
    assisting: assisting + other.assisting,
  );

  @override
  List<Object?> get props => [main, assisting];
}

/// The sets [sets] working sets of one exercise give each of its muscles:
/// as main sets for every main muscle, as assisting sets for every
/// secondary one (SPEC.md, "Volume"). Programs and done workouts count
/// with this alike.
Map<Muscle, MuscleSets> muscleSets({
  required Iterable<Muscle> main,
  required Iterable<Muscle> secondary,
  required num sets,
}) {
  final result = <Muscle, MuscleSets>{};
  for (final muscle in main) {
    result[muscle] =
        (result[muscle] ?? const MuscleSets()) +
        MuscleSets(main: sets.toDouble());
  }
  for (final muscle in secondary) {
    result[muscle] =
        (result[muscle] ?? const MuscleSets()) +
        MuscleSets(assisting: sets.toDouble());
  }
  return result;
}

/// Adds [more] to [total], muscle by muscle.
void addMuscleSets(
  Map<Muscle, MuscleSets> total,
  Map<Muscle, MuscleSets> more,
) {
  for (final MapEntry(key: muscle, value: sets) in more.entries) {
    total[muscle] = (total[muscle] ?? const MuscleSets()) + sets;
  }
}

/// The [MuscleSets.total] of each muscle of [sets].
Map<Muscle, double> countedSets(Map<Muscle, MuscleSets> sets) => {
  for (final MapEntry(:key, :value) in sets.entries) key: value.total,
};

/// How many muscles a free user sees the sets of.
const freeMuscleCount = 3;

/// Splits [muscles], in the order given, into those a free user sees (the
/// [freeMuscleCount] with the most sets, the earlier of equal ones first)
/// and the [locked] rest, each in the order given. Nothing is locked unless
/// more than [freeMuscleCount] muscles have sets.
({List<T> open, List<T> locked}) splitFreeMuscles<T>(
  List<T> muscles,
  double Function(T muscle) setsOf,
) {
  if (muscles.where((muscle) => setsOf(muscle) > 0).length <= freeMuscleCount) {
    return (open: muscles, locked: const []);
  }
  final byIndex = [for (var i = 0; i < muscles.length; i++) i]
    ..sort((a, b) {
      final bySets = setsOf(muscles[b]).compareTo(setsOf(muscles[a]));
      return bySets != 0 ? bySets : a.compareTo(b);
    });
  final open = byIndex.take(freeMuscleCount).toSet();
  return (
    open: [
      for (var i = 0; i < muscles.length; i++)
        if (open.contains(i)) muscles[i],
    ],
    locked: [
      for (var i = 0; i < muscles.length; i++)
        if (!open.contains(i)) muscles[i],
    ],
  );
}

/// The muscles of [sets] a free user cannot see, by the same rule as
/// [splitFreeMuscles] over every muscle in vocabulary order, so a card, a
/// list and a sheet agree on which ones.
Set<Muscle> lockedMuscles(Map<Muscle, double> sets) => {
  for (final muscle in splitFreeMuscles(
    Muscle.values,
    (muscle) => sets[muscle] ?? 0,
  ).locked)
    muscle,
};
