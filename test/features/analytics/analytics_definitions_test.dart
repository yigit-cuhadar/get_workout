import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What forge_analytics' `AccountAnalytics` sends besides the catalogue:
/// the `method` of `sign_up` and `login`, and the user property `account`.
const _forgeParameters = {'method'};
const _forgeProperties = {'account'};

void main() {
  final source = File('lib/features/analytics/domain/analytics.dart')
      .readAsStringSync();
  final parameters = {
    ..._forgeParameters,
    for (final m in RegExp(r"'([a-z_]+)':").allMatches(source)) m.group(1)!,
  };
  final properties = {
    ..._forgeProperties,
    for (final m in RegExp(r"_property\(\s*'([^']+)'").allMatches(source))
      m.group(1)!,
  };
  final definitions = jsonDecode(
    File('analytics/definitions.json').readAsStringSync(),
  ) as Map<String, Object?>;
  List<Map<String, Object?>> listed(String kind) => [
    for (final item in definitions[kind]! as List<Object?>)
      item! as Map<String, Object?>,
  ];

  test('the catalogue is found', () {
    expect(parameters, containsAll(['layout', 'feature', 'self_ended']));
    expect(properties, contains('app_language'));
  });

  test('every custom dimension is a parameter or property the app '
      'sends', () {
    for (final dimension in listed('dimensions')) {
      final name = dimension['name'];
      expect(
        dimension['scope'] == 'USER' ? properties : parameters,
        contains(name),
        reason: '$name (${dimension['scope']})',
      );
    }
  });

  test('every custom metric is a parameter the app sends', () {
    for (final metric in listed('metrics')) {
      expect(parameters, contains(metric['name']));
    }
  });
}
