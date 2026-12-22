import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/core/offline_reports.dart';

void main() {
  test('reports every error but having no connection', () {
    final reported = <Object>[];
    final report = exceptOffline((error, _, _) => reported.add(error));
    report(const NetworkFailure(), null, 'settings: retrying');
    report(const PermissionFailure(), null, 'settings: retrying');
    expect(reported, [isA<PermissionFailure>()]);
  });
}
