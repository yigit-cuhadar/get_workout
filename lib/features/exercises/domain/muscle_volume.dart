import 'vocabulary.dart';

/// The sets [sets] working sets of one exercise give each of its muscles
/// (SPEC.md, "Volume"): 1 per set for every main muscle, 0.5 for every
/// secondary one. Programs and done workouts count with this alike.
Map<Muscle, double> muscleSets({
  required Iterable<Muscle> main,
  required Iterable<Muscle> secondary,
  required num sets,
}) {
  final result = <Muscle, double>{};
  for (final (muscles, share) in [(main, 1.0), (secondary, 0.5)]) {
    for (final muscle in muscles) {
      result[muscle] = (result[muscle] ?? 0) + sets * share;
    }
  }
  return result;
}

/// Adds [more] to [total], muscle by muscle.
void addMuscleSets(Map<Muscle, double> total, Map<Muscle, double> more) {
  for (final MapEntry(key: muscle, value: sets) in more.entries) {
    total[muscle] = (total[muscle] ?? 0) + sets;
  }
}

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
