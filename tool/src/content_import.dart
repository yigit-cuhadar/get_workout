// Pure parts of tool/import_content.dart: turning content JSON (exercises,
// programs and animations) into Firestore documents, hashing them and deciding what to
// write.
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:get_workout/features/exercises/data/exercise_content.dart';

export 'package:get_workout/features/exercises/data/exercise_content.dart'
    show exerciseContent;

/// Firestore allows at most 500 writes in one commit.
const maxWritesPerCommit = 500;

/// Firestore refuses a commit it counts as too big, index entries
/// included, well before 10 MiB of JSON; 8 MiB of exercises in 24
/// languages was refused, 2 MiB batches pass.
const maxBytesPerCommit = 2 * 1024 * 1024;

/// JSON with map keys sorted at every level, so equal content always gives
/// the same string.
String canonicalJson(Object? value) => jsonEncode(_sortKeys(value));

Object? _sortKeys(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: _sortKeys(value[key])};
  }
  if (value is List) return [for (final item in value) _sortKeys(item)];
  return value;
}

/// SHA-256 of the canonical JSON of [content], as hex.
String contentHash(Map<String, Object?> content) =>
    sha256.convert(utf8.encode(canonicalJson(content))).toString();

/// A Firestore REST `Value` for a JSON value.
Map<String, Object?> encodeValue(Object? value, {bool inArray = false}) {
  return switch (value) {
    null => {'nullValue': null},
    bool() => {'booleanValue': value},
    int() => {'integerValue': '$value'},
    double() => {'doubleValue': value},
    String() => {'stringValue': value},
    List() when inArray => throw ArgumentError.value(
      value,
      'value',
      'Firestore does not allow arrays directly inside arrays',
    ),
    List() => {
      'arrayValue': {
        if (value.isNotEmpty)
          'values': [
            for (final item in value) encodeValue(item, inArray: true),
          ],
      },
    },
    Map() => {
      'mapValue': {if (value.isNotEmpty) 'fields': encodeFields(value.cast())},
    },
    _ => throw ArgumentError.value(value, 'value', 'not a JSON value'),
  };
}

/// Firestore REST `fields` for a map.
Map<String, Object?> encodeFields(Map<String, Object?> map) => {
  for (final entry in map.entries) entry.key: encodeValue(entry.value),
};

/// A content document ready to be written.
class ContentDoc {
  ContentDoc(this.path, this.content) : hash = contentHash(content);

  /// `exercises/<id>` for an entry of `content/exercises/*.json`.
  factory ContentDoc.exercise(Map<String, Object?> json) =>
      ContentDoc('exercises/${json['id']}', exerciseContent(json));

  /// The document path below `documents/`, e.g. `exercises/ex_a`.
  final String path;
  final Map<String, Object?> content;
  final String hash;

  /// The stored fields: the content plus its `contentHash`. `updatedAt` is
  /// added by the server through a field transform.
  Map<String, Object?> get fields =>
      encodeFields({...content, 'contentHash': hash});
}

/// A JSON value for a Firestore REST `Value`. Types the content never uses
/// (timestamps, references, ...) come back as `{kind: raw}`, so a document
/// holding one never matches a hash of file content.
Object? decodeValue(Map<String, Object?> value) {
  final MapEntry(key: kind, value: raw) = value.entries.single;
  return switch (kind) {
    'nullValue' => null,
    'booleanValue' || 'stringValue' => raw,
    'integerValue' => int.parse(raw! as String),
    // JSON may carry 1.0 as 1, and NaN or Infinity as strings.
    'doubleValue' when raw is num => raw.toDouble(),
    'doubleValue' => double.parse(raw! as String),
    'arrayValue' => [
      for (final item
          in (raw! as Map<String, Object?>)['values'] as List<Object?>? ??
              const [])
        decodeValue(item! as Map<String, Object?>),
    ],
    'mapValue' => decodeFields(
      (raw! as Map<String, Object?>)['fields'] as Map<String, Object?>? ??
          const {},
    ),
    _ => {kind: raw},
  };
}

/// JSON for Firestore REST `fields`.
Map<String, Object?> decodeFields(Map<String, Object?> fields) => {
  for (final MapEntry(:key, :value) in fields.entries)
    key: decodeValue(value! as Map<String, Object?>),
};

/// The two documents of a `content/programs/<id>.json`: the catalog card
/// `programs/<id>` (every field but `id` and `days`) and its detail
/// `programs/<id>/detail/main` (`days`), each with its own hash, so the card
/// list never loads the days and either can change alone.
({ContentDoc card, ContentDoc detail}) programDocs(Map<String, Object?> json) {
  final path = 'programs/${json['id']}';
  return (
    card: ContentDoc(
      path,
      Map<String, Object?>.of(json)
        ..remove('id')
        ..remove('days'),
    ),
    detail: ContentDoc('$path/detail/main', {'days': json['days']}),
  );
}

/// `exercises/<id>/animation/main` for the approved recipe of exercise [id]:
/// the recipe as JSON text, since Firestore cannot store the arrays inside
/// arrays it is made of. Statuses and notes are left out, and so is every
/// mistake not approved itself; one no pose can show (`shown: false`) stays.
///
/// With [draft], `exercises/<id>/animation/draft` for a recipe still under
/// review, which only admins see in the app: every mistake stays.
ContentDoc animationDoc(
  String id,
  Map<String, Object?> recipe, {
  bool draft = false,
}) {
  final stored = _withoutReview(recipe);
  if (recipe['mistakes'] case final List<Object?> mistakes) {
    stored['mistakes'] = [
      for (final mistake in mistakes.cast<Map<String, Object?>>())
        if (draft ||
            mistake['shown'] == false ||
            mistake['status'] == 'approved')
          _withoutReview(mistake),
    ];
  }
  return ContentDoc('exercises/$id/animation/${draft ? 'draft' : 'main'}', {
    'recipe': canonicalJson(stored),
  });
}

/// `animationKits/main`: the approved kits of `_kits.json`, without their
/// status, as JSON text like the recipes. With [draft],
/// `animationKits/draft`: every kit, for the recipes still under review.
ContentDoc animationKitsDoc(Map<String, Object?> kits, {bool draft = false}) =>
    ContentDoc('animationKits/${draft ? 'draft' : 'main'}', {
      'kits': canonicalJson({
        for (final MapEntry(key: name, value: kit) in kits.entries)
          if (kit is Map<String, Object?> &&
              (draft || kit['status'] == 'approved'))
            name: _withoutReview(kit),
      }),
    });

Map<String, Object?> _withoutReview(Map<String, Object?> json) => Map.of(json)
  ..remove('status')
  ..remove('note');

/// What the import needs to know about an existing content document.
class RemoteDocument {
  RemoteDocument({
    required this.storedHash,
    required this.actualHash,
    required this.updateTime,
  });

  /// Hashes the decoded [fields] of a document read with [updateTime].
  factory RemoteDocument.fromFields(
    Map<String, Object?> fields,
    String updateTime,
  ) {
    final content = Map<String, Object?>.of(fields)
      ..remove('contentHash')
      ..remove('updatedAt');
    // A whole number written from the web (the admin panel) is stored as an
    // integer; an exercise file's 2 and 2.0 are the same increment.
    final increment = content['incrementKg'];
    if (increment is int) content['incrementKg'] = increment.toDouble();
    final stored = fields['contentHash'];
    return RemoteDocument(
      storedHash: stored is String ? stored : null,
      actualHash: contentHash(content),
      updateTime: updateTime,
    );
  }

  /// The `contentHash` field, written by the last import.
  final String? storedHash;

  /// The hash of what the document holds now.
  final String actualHash;

  /// Used as the write precondition.
  final String updateTime;

  /// Changed since the last import, by the admin panel or by hand: the panel
  /// leaves `contentHash` alone, so it no longer matches.
  bool get editedElsewhere => storedHash != actualHash;
}

/// The unit [path] is imported in: its top-level document. A program's card
/// `programs/<id>` and its detail `programs/<id>/detail/main` are one unit,
/// written together or not at all; an exercise is a unit of its own.
String importUnit(String path) => path.split('/').take(2).join('/');

/// What an import does, by document path. Each list is sorted, so exercises
/// come before programs and a card before its detail.
class ImportPlan {
  ImportPlan({
    required this.created,
    required this.updated,
    required this.unchanged,
    required this.edited,
    required this.held,
    required this.orphaned,
    required this.force,
  });

  final List<String> created;
  final List<String> updated;
  final List<String> unchanged;

  /// Edited outside the import and different from the file. Skipped unless
  /// [force], so an edit made in the admin panel is never lost silently.
  final List<String> edited;

  /// New or changed, but in the same [importUnit] as an [edited] document
  /// and so held back with it (never with [force]): a program's card and
  /// detail never get out of step. Not in [created] or [updated].
  final List<String> held;

  /// In Firestore but not in the files. Never deleted: content is retired by
  /// setting `status` in its file.
  final List<String> orphaned;

  final bool force;

  List<String> get toWrite =>
      [...created, ...updated, if (force) ...edited]..sort();

  /// Edited documents left as they are; the import then fails.
  List<String> get skipped => force ? const [] : edited;
}

/// Compares the files' hashes ([local]) with what Firestore holds ([remote]).
ImportPlan planImport(
  Map<String, String> local,
  Map<String, RemoteDocument> remote, {
  bool force = false,
}) {
  final created = <String>[], updated = <String>[], unchanged = <String>[];
  final edited = <String>[];
  for (final MapEntry(key: id, value: hash) in local.entries) {
    final existing = remote[id];
    if (existing == null) {
      created.add(id);
    } else if (existing.actualHash == hash) {
      // Same content as the file. Rewrite only to repair a stale hash.
      (existing.editedElsewhere ? updated : unchanged).add(id);
    } else if (existing.editedElsewhere) {
      edited.add(id);
    } else {
      updated.add(id);
    }
  }
  final orphaned = remote.keys.where((id) => !local.containsKey(id)).toList();
  final editedUnits = force ? const <String>{} : edited.map(importUnit).toSet();
  bool isHeld(String id) => editedUnits.contains(importUnit(id));
  final held = [...created, ...updated].where(isHeld).toList();
  created.removeWhere(isHeld);
  updated.removeWhere(isHeld);
  return ImportPlan(
    created: created..sort(),
    updated: updated..sort(),
    unchanged: unchanged..sort(),
    edited: edited..sort(),
    held: held..sort(),
    orphaned: orphaned..sort(),
    force: force,
  );
}

/// [paths] grouped by [importUnit], in order of first appearance.
List<List<String>> groupByUnit(List<String> paths) {
  final units = <String, List<String>>{};
  for (final path in paths) {
    (units[importUnit(path)] ??= []).add(path);
  }
  return units.values.toList();
}

/// Packs [units] in order into batches of at most [size] items and, when
/// [weight] is given, at most [maxWeight] in weight, never splitting a
/// unit, so each unit is committed atomically.
List<List<T>> packUnits<T>(
  List<List<T>> units, {
  int size = maxWritesPerCommit,
  int Function(T item)? weight,
  int maxWeight = maxBytesPerCommit,
}) {
  int weightOf(List<T> items) =>
      weight == null ? 0 : items.fold(0, (sum, item) => sum + weight(item));
  final result = <List<T>>[];
  var batch = <T>[];
  var batchWeight = 0;
  for (final unit in units) {
    final unitWeight = weightOf(unit);
    if (unit.length > size || unitWeight > maxWeight) {
      throw ArgumentError.value(unit.length, 'units', 'a unit exceeds a batch');
    }
    if (batch.length + unit.length > size ||
        batchWeight + unitWeight > maxWeight) {
      result.add(batch);
      batch = [];
      batchWeight = 0;
    }
    batch.addAll(unit);
    batchWeight += unitWeight;
  }
  if (batch.isNotEmpty) result.add(batch);
  return result;
}

/// A `documents:commit` write that deletes the document at [path], read
/// with [updateTime], unless it changed since.
Map<String, Object?> deleteWrite(
  String databasePath,
  String path, {
  required String updateTime,
}) => {
  'delete': '$databasePath/documents/$path',
  'currentDocument': {'updateTime': updateTime},
};

/// A `documents:commit` write that replaces the document at [doc]'s path
/// with it and sets `updatedAt` to the server time. With [updateTime] (from the read) it
/// only succeeds if the document has not changed since; without it, only if
/// the document still does not exist.
Map<String, Object?> contentWrite(
  String databasePath,
  ContentDoc doc, {
  String? updateTime,
}) => {
  'update': {
    'name': '$databasePath/documents/${doc.path}',
    'fields': doc.fields,
  },
  'updateTransforms': [
    {'fieldPath': 'updatedAt', 'setToServerValue': 'REQUEST_TIME'},
  ],
  'currentDocument': updateTime == null
      ? {'exists': false}
      : {'updateTime': updateTime},
};
