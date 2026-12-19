import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

/// gen-l10n passes a plural's `=1{…}` to `Intl.pluralLogic` as `one`, so
/// without a `one{…}` after it, its text shows for every number of the
/// language's `one` category: in Ukrainian for 21 and 81 as well as 1.
/// Wherever that category holds more than the number 1, a `=1` written for
/// 1 alone needs a `one` after it, and a `one` must not be written so.
void main() {
  final dir = Directory('lib/l10n');
  final template = _read(File('${dir.path}/app_en.arb'));
  final types = <String, Map<String, String>>{
    for (final MapEntry(:key, :value) in template.entries)
      if (key.startsWith('@') && value is Map && value['placeholders'] is Map)
        key.substring(1): {
          for (final MapEntry(:key, :value)
              in (value['placeholders'] as Map).entries)
            key as String: ((value as Map)['type'] as String?) ?? 'Object',
        },
  };

  test('no =1 text stands for other numbers of a one category', () {
    final findings = <String>[];
    final files = dir.listSync().whereType<File>().where(
      (f) => RegExp(r'app_\w+\.arb$').hasMatch(f.path),
    );
    for (final file in files) {
      final locale = file.path.split('app_').last.replaceAll('.arb', '');
      final language = locale.split('_').first;
      final others = _alsoOne(language);
      for (final MapEntry(:key, :value) in _read(file).entries) {
        if (key.startsWith('@') || value is! String) continue;
        for (final plural in _plurals(value)) {
          final one = plural.cases['one'];
          final literal = one ?? plural.cases['=1'];
          if (literal == null ||
              !_forOneOnly(literal, plural.argument, bareOnly: one != null)) {
            continue;
          }
          final fractional = const {
            'num',
            'double',
          }.contains(types[key]?[plural.argument]);
          final reached = others
              .where((n) => fractional || n == n.truncate())
              .toList();
          if (reached.isNotEmpty) {
            final branch = one == null ? '=1' : 'one';
            findings.add('$locale $key: $branch "$literal" also for $reached');
          }
        }
      }
    }
    expect(findings..sort(), isEmpty, reason: findings.join('\n'));
  });
}

/// Whether [text] reads for the number 1 alone: it has a literal 1 and not
/// [argument]'s placeholder or, unless [bareOnly], no placeholder at all
/// (a `one` may well be a bare noun, the count shown beside it).
bool _forOneOnly(String text, String argument, {required bool bareOnly}) {
  if (text.contains('{$argument}')) return false;
  final bare = text.replaceAll(RegExp(r'\{[^{}]*\}'), '');
  return bare.contains('1') || (!bareOnly && !text.contains('{'));
}

Map<String, Object?> _read(File file) =>
    jsonDecode(file.readAsStringSync()) as Map<String, Object?>;

/// The numbers but 0 and 1 of [language]'s `one` category, from a sample.
/// A count of 0 is left out: the messages with a set number in their `one`
/// never get it, and `tools/arb_check.py` checks the French and Portuguese
/// plurals that could.
List<num> _alsoOne(String language) => [
  for (final num n in [for (var i = 2; i <= 1001; i++) i, 0.5, 1.5, 2.5, 21.5])
    if (Intl.pluralLogic(
          n,
          locale: language,
          one: 'one',
          other: 'other',
          useExplicitNumberCases: false,
        ) ==
        'one')
      n,
].take(4).toList();

typedef _Plural = ({String argument, Map<String, String> cases});

/// Every plural in [text], nested ones included.
List<_Plural> _plurals(String text) {
  final found = <_Plural>[];
  var pos = 0;

  String until(String stops) {
    final start = pos;
    while (pos < text.length && !stops.contains(text[pos])) {
      pos++;
    }
    return text.substring(start, pos).trim();
  }

  late void Function() message;

  void argument() {
    final name = until(',}');
    if (text[pos] == '}') {
      pos++;
      return;
    }
    pos++;
    final kind = until(',}');
    if (!const {'plural', 'select', 'selectordinal'}.contains(kind)) {
      until('}');
      pos++;
      return;
    }
    pos++;
    final cases = <String, String>{};
    while (true) {
      final selector = until('{}');
      if (text[pos] == '}') {
        pos++;
        break;
      }
      pos++;
      final start = pos;
      message();
      cases[selector] = text.substring(start, pos);
      pos++;
    }
    if (kind == 'plural') found.add((argument: name, cases: cases));
  }

  message = () {
    while (pos < text.length && text[pos] != '}') {
      if (text[pos] == '{') {
        pos++;
        argument();
      } else {
        pos++;
      }
    }
  };

  message();
  return found;
}
