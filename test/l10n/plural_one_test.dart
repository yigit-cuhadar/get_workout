import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

/// gen-l10n passes a plural's `=1{…}` and `one{…}` to `Intl.pluralLogic`
/// as its `one`, the later of the two winning, so the winner's text shows
/// for every number of the language's `one` category: in Ukrainian for 21
/// and 81 as well as 1. Wherever that category holds more than the number
/// 1, the winner must not be written for 1 alone. A `one` that writes the
/// number as a word ("один подход") cannot be told from a legitimate
/// bare-noun `one`, so it is not caught.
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

  test('no =1 or one text stands for other numbers of a one category', () {
    final findings = <String>[];
    final files = dir.listSync().whereType<File>().where(
      (f) => RegExp(r'app_\w+\.arb$').hasMatch(f.path),
    );
    for (final file in files) {
      final locale = file.path.split('app_').last.replaceAll('.arb', '');
      final others = _alsoOne(locale.split('_').first);
      for (final MapEntry(:key, :value) in _read(file).entries) {
        if (key.startsWith('@') || value is! String) continue;
        for (final finding in _audit(
          value,
          others,
          fractional: (argument) =>
              const {'num', 'double'}.contains(types[key]?[argument]),
        )) {
          findings.add('$locale $key: $finding');
        }
      }
    }
    expect(findings..sort(), isEmpty, reason: findings.join('\n'));
  });

  test('the audit reads the later of =1 and one', () {
    final uk = _alsoOne('uk');
    bool flagged(String text) =>
        _audit(text, uk, fractional: (_) => false).isNotEmpty;
    expect(
      flagged(
        '{count, plural, one{усього {count}} =1{усього 1} other{усього {count}}}',
      ),
      isTrue,
    );
    expect(
      flagged(
        '{count, plural, =1{усього 1} one{усього {count}} other{усього {count}}}',
      ),
      isFalse,
    );
  });
}

/// What is wrong in [text]: each plural whose winning `=1` or `one` is
/// written for 1 alone though [others] (whole ones, unless [fractional]
/// says its argument may be fractional) share its category.
List<String> _audit(
  String text,
  List<num> others, {
  required bool Function(String argument) fractional,
}) => [
  for (final plural in _plurals(text))
    if (plural.cases.keys.lastWhere(
          (k) => k == '=1' || k == 'one',
          orElse: () => '',
        )
        case final branch when branch.isNotEmpty)
      if (_forOneOnly(
        plural.cases[branch]!,
        plural.argument,
        bareOnly: branch == 'one',
      ))
        if (others
                .where((n) => fractional(plural.argument) || n == n.truncate())
                .toList()
            case final reached when reached.isNotEmpty)
          '$branch "${plural.cases[branch]}" also for $reached',
];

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
/// A count of 0 is not audited here: where French, Portuguese and Hindi
/// could reach it, those messages are read by hand.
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
