// Validates the exercise animations in content/animations: the recipes
// (<exercise id>.json) and the gear kits (_kits.json), in the format of
// tool/animation/recipe.py, against the catalogue. Geometry is checked by
// tool/animation/validate.py.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:get_workout/features/exercises/domain/content_rules.dart';

const kitsFile = '_kits.json';
const recipeStatuses = {'draft', 'review', 'approved', 'fix'};
const kitStatuses = {'draft', 'approved'};

/// Metres a travelling recipe moves a loop at least, as in recipe.py.
const leastTravel = 0.25;

/// A recipe file, `content/animations/<id>.json`.
class RecipeEntry {
  RecipeEntry(this.id, this.data);

  /// The exercise it animates.
  final String id;
  final Map<String, Object?> data;

  bool get isApproved => data['status'] == 'approved';
}

/// What [validateAnimations] read.
class AnimationContent {
  AnimationContent(this.kits, this.recipes);

  /// Kit name to kit.
  final Map<String, Object?> kits;
  final List<RecipeEntry> recipes;
}

/// Reads the kits and the recipes in [dir] (which must exist), adding a
/// problem to [errors] for each rule broken. [library] is the catalogue by
/// id.
AnimationContent validateAnimations(
  Directory dir,
  Map<String, ExerciseEntry> library,
  List<String> errors,
) {
  final kits = _kits(File('${dir.path}/$kitsFile'), errors);
  final recipes = <RecipeEntry>[];
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .where((f) => !f.path.endsWith('/$kitsFile'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    final id = name.substring(0, name.length - '.json'.length);
    final Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      errors.add('$name: invalid JSON: ${e.message}');
      continue;
    }
    if (decoded is! Map<String, Object?>) {
      errors.add('$name: top level must be a JSON object');
      continue;
    }
    final exercise = library[id];
    if (exercise == null) {
      errors.add('$name: no catalogue exercise $id');
      continue;
    }
    final recipe = RecipeEntry(id, decoded);
    errors.addAll([
      for (final problem in _recipeProblems(recipe, exercise, kits))
        '$name: $problem',
    ]);
    recipes.add(recipe);
  }
  return AnimationContent(kits, recipes);
}

Map<String, Object?> _kits(File file, List<String> errors) {
  final Object? decoded;
  try {
    decoded = jsonDecode(file.readAsStringSync());
  } on FileSystemException {
    errors.add('$kitsFile: missing');
    return const {};
  } on FormatException catch (e) {
    errors.add('$kitsFile: invalid JSON: ${e.message}');
    return const {};
  }
  if (decoded is! Map<String, Object?>) {
    errors.add('$kitsFile: top level must be a JSON object');
    return const {};
  }
  for (final MapEntry(key: name, value: kit) in decoded.entries) {
    if (kit is! Map<String, Object?>) {
      errors.add('$kitsFile: kit $name is not an object');
    } else if (!kitStatuses.contains(kit['status'])) {
      errors.add(
        '$kitsFile: kit $name has status ${kit['status']}, not one of '
        '${kitStatuses.join(', ')}',
      );
    } else if (!_aims(kit).every(_isAim)) {
      errors.add(
        '$kitsFile: kit $name: an aimed point is '
        '{"aim": [from, to, up], "at": [x, y, z]}',
      );
    }
  }
  return decoded;
}

/// Every aimed point in [value], a kit or a part of one.
Iterable<Map<Object?, Object?>> _aims(Object? value) sync* {
  if (value is Map) {
    if (value.containsKey('aim')) yield value;
    for (final v in value.values) {
      yield* _aims(v);
    }
  } else if (value is List) {
    for (final v in value) {
      yield* _aims(v);
    }
  }
}

bool _isAim(Map<Object?, Object?> point) =>
    point['aim'] is List &&
    (point['aim'] as List).length == 3 &&
    point['at'] is List &&
    (point['at'] as List).length == 3;

/// A hand's `thumb` in [poses] is [roll, swing] or [roll, swing, open].
List<String> _poseProblems(Object? poses, String where) => [
  if (poses is Map)
    for (final MapEntry(key: name, value: pose) in poses.entries)
      for (final hand in const ['hand', 'hand_L', 'hand_R'])
        if (pose is Map && pose[hand] is Map)
          if ((pose[hand] as Map)['thumb'] case final thumb?)
            if (thumb is! List ||
                thumb.length < 2 ||
                thumb.length > 3 ||
                thumb.any((v) => v is! num))
              '$where $name: a thumb is [roll, swing, open?] in degrees',
];

List<String> _recipeProblems(
  RecipeEntry recipe,
  ExerciseEntry exercise,
  Map<String, Object?> kits,
) {
  final data = recipe.data;
  final problems = <String>[];
  if (!recipeStatuses.contains(data['status'])) {
    problems.add(
      'status ${data['status']} is not one of ${recipeStatuses.join(', ')}',
    );
  }
  final poses = data['poses'];
  final poseNames = poses is Map ? poses.keys.toSet() : const <Object?>{};
  if (poseNames.isEmpty) problems.add('poses must be a non-empty object');
  problems.addAll(_poseProblems(poses, 'pose'));
  final travel = data['travel'];
  switch (travel) {
    case null:
      break;
    case [final num x, final num y]:
      if (math.sqrt(x * x + y * y) < leastTravel) {
        problems.add('travel must be at least $leastTravel m a loop');
      }
    default:
      problems.add('travel must be [x, y] metres');
  }
  final gear = data['gear'];
  problems.addAll(_gearProblems(gear, kits, recipe.isApproved));
  problems.addAll(
    _keyProblems(
      data['keys'],
      poseNames,
      'keys',
      moves: travel != null || _cycles(gear, kits),
    ),
  );

  final lines = _mistakeCount(exercise);
  final seen = <Object?>{};
  final mistakes = data['mistakes'] ?? const <Object?>[];
  if (mistakes is! List) {
    problems.add('mistakes must be a list');
    return problems;
  }
  for (final mistake in mistakes) {
    if (mistake is! Map<String, Object?>) {
      problems.add('a mistake is not an object');
      continue;
    }
    final line = mistake['line'];
    final where = 'mistake line $line';
    if (line is! int || line < 0 || line >= lines) {
      problems.add('$where is not one of the exercise\'s $lines mistakes');
    } else if (!seen.add(line)) {
      problems.add('$where appears twice');
    }
    if (mistake['shown'] == false) continue;
    if (!recipeStatuses.contains(mistake['status'])) {
      problems.add(
        '$where: status ${mistake['status']} is not one of '
        '${recipeStatuses.join(', ')}',
      );
    }
    final own = mistake['poses'];
    problems.addAll(_poseProblems(own, '$where pose'));
    final ownGear = mistake['gear'];
    if (ownGear != null) {
      problems.addAll([
        for (final problem in _gearProblems(ownGear, kits, recipe.isApproved))
          '$where: $problem',
      ]);
    }
    problems.addAll(
      _keyProblems(
        mistake['keys'] ?? data['keys'],
        {...poseNames, if (own is Map) ...own.keys},
        '$where keys',
        moves: travel != null || _cycles(ownGear ?? gear, kits),
      ),
    );
  }
  return problems;
}

/// The fewest `mistakes` lines in any of the exercise's languages.
int _mistakeCount(ExerciseEntry exercise) {
  final l10n = exercise.data['l10n'];
  if (l10n is! Map || l10n.isEmpty) return 0;
  return [
    for (final text in l10n.values)
      text is Map && text['mistakes'] is List
          ? (text['mistakes'] as List).length
          : 0,
  ].reduce((a, b) => a < b ? a : b);
}

/// A list of kit uses, each naming a kit of [kits], only approved ones in an
/// approved recipe.
List<String> _gearProblems(
  Object? gear,
  Map<String, Object?> kits,
  bool approved,
) {
  if (gear is! List) return ['gear must be a list'];
  final problems = <String>[];
  for (final use in gear) {
    final name = use is Map ? use['kit'] : null;
    final kit = kits[name];
    if (kit == null) {
      problems.add('gear names no kit $name');
    } else if (approved && kit is Map && kit['status'] != 'approved') {
      problems.add('approved, but kit $name is not');
    }
  }
  return problems;
}

/// Whether a kit of [gear] turns a value round in cycles.
bool _cycles(Object? gear, Map<String, Object?> kits) =>
    gear is List &&
    gear.any((use) {
      final kit = kits[use is Map ? use['kit'] : null];
      return kit is Map &&
          kit['cycle'] is Map &&
          (kit['cycle'] as Map).isNotEmpty;
    });

/// `keys` are `[seconds, pose]` pairs naming [poses], from 0, ending on the
/// first pose so the loop does not jump. When the body [moves] over the
/// floor or a kit's value turns round, the last pose may be another one
/// that equals the first in the body's frame and modulo the cycles, which
/// tool/animation/validate.py checks.
List<String> _keyProblems(
  Object? keys,
  Set<Object?> poses,
  String where, {
  required bool moves,
}) {
  if (keys is! List || keys.isEmpty) return ['$where must be a non-empty list'];
  final problems = <String>[];
  for (final key in keys) {
    if (key is! List || key.length != 2 || key[0] is! num) {
      problems.add('$where: $key is not [seconds, pose]');
    } else if (!poses.contains(key[1])) {
      problems.add('$where: no pose ${key[1]}');
    }
  }
  if (problems.isNotEmpty) return problems;
  final first = keys.first as List, last = keys.last as List;
  return [
    if (first[0] != 0) '$where must start at 0',
    if (!moves && last[1] != first[1])
      '$where must end on the first pose, ${first[1]}',
  ];
}
