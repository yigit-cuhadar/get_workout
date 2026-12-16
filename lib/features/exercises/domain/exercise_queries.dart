import 'package:forge_core/forge_core.dart';

import 'exercise.dart';
import 'vocabulary.dart';

extension ExerciseEquipment on Exercise {
  /// Whether [owned] covers [Exercise.equipment] or one of the
  /// [Exercise.equipmentAlternatives] sets. Bodyweight is always owned, and
  /// a custom exercise without equipment needs none.
  bool isDoableWith(Set<Equipment> owned) {
    bool covered(List<Equipment> set) => set.every(
      (item) => item == Equipment.bodyweight || owned.contains(item),
    );
    return covered(equipment) || equipmentAlternatives.any(covered);
  }
}

/// The catalogue's [exercises] that can be done with [owned], in their
/// order; the user's own exercises are left out.
List<Exercise> doableExercises(
  Iterable<Exercise> exercises,
  Set<Equipment> owned,
) => exercises
    .where((exercise) => !exercise.isCustom && exercise.isDoableWith(owned))
    .toList();

/// The [exercises] whose name or an alias contains [query], ignoring case,
/// diacritics, spaces and punctuation ("push up" finds "Push-Up"). Names that
/// start with the query come first, then by popularity. A blank query
/// returns [exercises] unchanged.
List<Exercise> searchExercises(
  Iterable<Exercise> exercises,
  String query, {
  required String language,
}) {
  final needle = _foldForSearch(query);
  if (needle.isEmpty) return exercises.toList();
  final prefix = <Exercise>[];
  final other = <Exercise>[];
  for (final exercise in exercises) {
    final text = exercise.text(language);
    final name = _foldForSearch(text.name);
    if (name.startsWith(needle)) {
      prefix.add(exercise);
    } else if (name.contains(needle) ||
        text.aliases.any((alias) => _foldForSearch(alias).contains(needle))) {
      other.add(exercise);
    }
  }
  return [
    ...prefix..sort(compareByPopularity),
    ...other..sort(compareByPopularity),
  ];
}

/// What the library shows. Within one criterion any selected value matches;
/// every criterion must match. Empty selections match everything.
class ExerciseFilter extends Equatable {
  const ExerciseFilter({
    this.muscles = const {},
    this.mainMusclesOnly = false,
    this.equipment = const {},
    this.levels = const {},
    this.movementPatterns = const {},
    this.doableWith,
  });

  /// Matched against main and secondary muscles, or main only with
  /// [mainMusclesOnly].
  final Set<Muscle> muscles;
  final bool mainMusclesOnly;

  /// Matched against [Exercise.equipment] only, not the alternative sets, so
  /// "dumbbell" lists dumbbell exercises.
  final Set<Equipment> equipment;

  /// A custom exercise has no level or movement pattern, so it never matches
  /// a selection of these.
  final Set<Level> levels;
  final Set<MovementPattern> movementPatterns;

  /// The user's equipment when only doable exercises should show; null shows
  /// all.
  final Set<Equipment>? doableWith;

  bool matches(Exercise exercise) {
    final worked = mainMusclesOnly
        ? exercise.mainMuscles
        : [...exercise.mainMuscles, ...exercise.secondaryMuscles];
    final owned = doableWith;
    return (muscles.isEmpty || worked.any(muscles.contains)) &&
        (equipment.isEmpty || exercise.equipment.any(equipment.contains)) &&
        (levels.isEmpty || levels.contains(exercise.level)) &&
        (movementPatterns.isEmpty ||
            movementPatterns.contains(exercise.movementPattern)) &&
        (owned == null || exercise.isDoableWith(owned));
  }

  @override
  List<Object?> get props => [
    muscles,
    mainMusclesOnly,
    equipment,
    levels,
    movementPatterns,
    doableWith,
  ];
}

List<Exercise> filterExercises(
  Iterable<Exercise> exercises,
  ExerciseFilter filter,
) => exercises.where(filter.matches).toList();

enum ExerciseSort { popularity, alphabetical }

List<Exercise> sortExercises(
  Iterable<Exercise> exercises,
  ExerciseSort sort, {
  required String language,
}) {
  final sorted = exercises.toList();
  switch (sort) {
    case ExerciseSort.popularity:
      sorted.sort(compareByPopularity);
    case ExerciseSort.alphabetical:
      final keys = {
        for (final exercise in sorted)
          exercise.id: _foldCase(exercise.text(language).name),
      };
      sorted.sort((a, b) {
        final byName = keys[a.id]!.compareTo(keys[b.id]!);
        return byName != 0 ? byName : compareByPopularity(a, b);
      });
  }
  return sorted;
}

/// What to suggest instead of [exercise]: its pinned alternatives in their
/// order, then the exercises sharing a main muscle and its movement pattern,
/// those doable with [owned] first, then by popularity. Excluded ones never
/// show, even when also pinned. A custom exercise has no movement pattern,
/// so it has no alternatives and is no one's.
List<Exercise> alternativesFor(
  Exercise exercise,
  Iterable<Exercise> catalogue, {
  required Set<Equipment> owned,
}) {
  final pattern = exercise.movementPattern;
  if (pattern == null) return const [];
  final byId = {for (final other in catalogue) other.id: other};
  final skip = {exercise.id, ...exercise.excludedAlternatives};
  final pinned = [
    for (final id in exercise.pinnedAlternatives)
      if (!skip.contains(id) && byId[id] != null) byId[id]!,
  ];
  skip.addAll(exercise.pinnedAlternatives);
  final computed = [
    for (final other in byId.values)
      if (!skip.contains(other.id) &&
          other.movementPattern == pattern &&
          other.mainMuscles.any(exercise.mainMuscles.contains))
        other,
  ];
  final doable = {
    for (final other in computed)
      if (other.isDoableWith(owned)) other.id,
  };
  computed.sort((a, b) {
    final aDoable = doable.contains(a.id);
    if (aDoable != doable.contains(b.id)) return aDoable ? -1 : 1;
    return compareByPopularity(a, b);
  });
  return [...pinned, ...computed];
}

/// The other exercises of [exercise]'s family, easier to harder; none for a
/// custom exercise, which has no family.
List<Exercise> variationsOf(Exercise exercise, Iterable<Exercise> catalogue) {
  final family = exercise.family;
  if (family == null) return const [];
  return [
    for (final other in catalogue)
      if (other.family == family && other.id != exercise.id) other,
  ]..sort((a, b) {
    final byRank = a.familyRank!.compareTo(b.familyRank!);
    return byRank != 0 ? byRank : compareByPopularity(a, b);
  });
}

/// [exercise]'s alternatives and variations for one list: an alternative of
/// the same family is left to the variations, so none is listed twice.
({List<Exercise> alternatives, List<Exercise> variations}) similarTo(
  Exercise exercise,
  Iterable<Exercise> catalogue, {
  required Set<Equipment> owned,
}) {
  final variations = variationsOf(exercise, catalogue);
  final variationIds = {for (final variation in variations) variation.id};
  return (
    alternatives: [
      for (final other in alternativesFor(exercise, catalogue, owned: owned))
        if (!variationIds.contains(other.id)) other,
    ],
    variations: variations,
  );
}

/// Custom exercises first, by name, as the user's own are what they look
/// for most; then popularity. Ties go by id, so the order is the same every
/// time.
int compareByPopularity(Exercise a, Exercise b) {
  final aPopularity = a.popularity;
  final bPopularity = b.popularity;
  final int order;
  if (aPopularity == null || bPopularity == null) {
    order = aPopularity == bPopularity
        ? _foldCase(a.text(Exercise.fallbackLanguage).name)
              .compareTo(_foldCase(b.text(Exercise.fallbackLanguage).name))
        : (aPopularity == null ? -1 : 1);
  } else {
    order = aPopularity.compareTo(bPopularity);
  }
  return order != 0 ? order : a.id.compareTo(b.id);
}

/// The [catalogue] with the user's [custom] exercises, by popularity.
List<Exercise> withCustomExercises(
  List<Exercise> catalogue,
  List<Exercise> custom,
) => custom.isEmpty
    ? catalogue
    : List.unmodifiable(
        <Exercise>[...custom, ...catalogue]..sort(compareByPopularity),
      );

/// [text] lowercased, without diacritics, spaces or punctuation (Catalan's
/// l·l is ll).
String _foldForSearch(String text) =>
    _foldCase(text).replaceAll(_notLetterOrDigit, '');

/// The marks [_foldCase] leaves are Devanagari's, part of its letters.
final _notLetterOrDigit = RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);

/// [text] lowercased and without diacritics, precomposed or combining.
String _foldCase(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_plainLetters[char] ?? char);
  }
  return buffer.toString().replaceAll(_diacritic, '');
}

/// Every combining mark but Devanagari's vowel signs and virama, which are
/// its spelling; its nukta, often left out, goes.
final _diacritic = RegExp(
  r'(?![\u0900-\u093B\u093D-\u097F])\p{M}',
  unicode: true,
);

final _plainLetters = {
  for (final MapEntry(key: plain, value: accented) in const {
    'a': 'àáâãäåāăąạảấầẩẫậắằẳẵặ',
    'c': 'çćĉċč',
    'd': 'ďđð',
    'e': 'èéêëēĕėęěẹẻẽếềểễệ',
    'g': 'ĝğġģ',
    'h': 'ĥħ',
    'i': 'ìíîïĩīĭįıỉị',
    'j': 'ĵ',
    'k': 'ķ',
    'l': 'ĺļľŀł',
    'n': 'ñńņňŉ',
    'o': 'òóôõöøōŏőọỏốồổỗộơớờởỡợ',
    'r': 'ŕŗř',
    's': 'śŝşšș',
    't': 'ţťŧț',
    'u': 'ùúûüũūŭůűųụủưứừửữự',
    'w': 'ŵ',
    'y': 'ýÿŷỳỵỷỹ',
    'z': 'źżž',
    'ss': 'ß',
    'ae': 'æ',
    'oe': 'œ',
    'th': 'þ',
    'α': 'ά',
    'ε': 'έ',
    'η': 'ή',
    'ι': 'ίϊΐ',
    'ο': 'ό',
    'υ': 'ύϋΰ',
    'ω': 'ώ',
    'σ': 'ς',
    'е': 'ё',
    'и': 'й',
    'і': 'ї',
    // Devanagari's letters with a nukta, without it.
    '\u0915': '\u0958',
    '\u0916': '\u0959',
    '\u0917': '\u095A',
    '\u091C': '\u095B',
    '\u0921': '\u095C',
    '\u0922': '\u095D',
    '\u092B': '\u095E',
    '\u092F': '\u095F',
    '\u0928': '\u0929',
    '\u0930': '\u0931',
    '\u0933': '\u0934',
  }.entries)
    for (final char in accented.split('')) char: plain,
};

/// The exercises of a muscle, split as the list shows them for one muscle.
typedef MuscleExercises = ({List<Exercise> main, List<Exercise> alsoWorks});

/// The [exercises] working [muscle]: [MuscleExercises.main] has it as a main
/// muscle, [MuscleExercises.alsoWorks] only as a secondary one. Each keeps
/// the order of [exercises].
MuscleExercises exercisesWorking(Muscle muscle, Iterable<Exercise> exercises) {
  final main = <Exercise>[];
  final alsoWorks = <Exercise>[];
  for (final exercise in exercises) {
    if (exercise.mainMuscles.contains(muscle)) {
      main.add(exercise);
    } else if (exercise.secondaryMuscles.contains(muscle)) {
      alsoWorks.add(exercise);
    }
  }
  return (main: main, alsoWorks: alsoWorks);
}
