import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/admin/support/support_admin_module.dart';
import 'package:get_workout/features/feedback/domain/feedback_source.dart';
import 'package:get_workout/features/feedback/feedback_module.dart';
import 'package:get_workout/features/notifications/notifications_module.dart';

/// The values the app hands forge_support and forge_messaging, against the
/// rules, indexes and functions that must agree with them.
void main() {
  final rules = File('firestore.rules').readAsStringSync();

  /// The `match` a nested [match] (as written, after `match `) sits in,
  /// by indentation.
  String parentOf(String match) {
    final lines = rules.split('\n');
    final at = lines.indexWhere((line) => line.trim() == 'match $match {');
    expect(at, isNot(-1), reason: '$match is matched');
    final indent = lines[at].indexOf('match');
    return lines
        .sublist(0, at)
        .lastWhere(
          (line) =>
              line.trimLeft().startsWith('match ') &&
              line.indexOf('match') < indent,
        )
        .trim();
  }

  test('the feedback sources are the ones the rules accept', () {
    final accepted = RegExp(r"data\.source in \[([^\]]*)\]")
        .firstMatch(rules)!
        .group(1)!;
    expect(
      [
        for (final quoted in accepted.split(','))
          quoted.trim().replaceAll("'", ''),
      ],
      [for (final source in FeedbackSource.values) source.name],
    );
  });

  test('feedback lives where the rules, indexes and reply function look', () {
    expect(FeedbackModule.path('u1'), 'users/u1/${FeedbackModule.collection}');
    expect(
      parentOf('/${FeedbackModule.collection}/{id}'),
      'match /users/{uid} {',
    );
    expect(
      rules,
      contains('match /{path=**}/${FeedbackModule.collection}/{id} {'),
    );
    expect(
      File('firestore.indexes.json').readAsStringSync(),
      contains('"collectionGroup": "${FeedbackModule.collection}"'),
    );
    final threadPath = RegExp(r'const THREAD_PATH = /(.*)/;')
        .firstMatch(
          File('functions/src/send_support_reply.ts').readAsStringSync(),
        )!
        .group(1)!;
    expect(
      RegExp(threadPath).hasMatch('${FeedbackModule.path('u1')}/abc'),
      isTrue,
    );
  });

  test('devices live where the rules look', () {
    expect(NotificationsModule.devices('u1'), 'users/u1/devices');
    expect(parentOf('/devices/{installId}'), 'match /users/{uid} {');
  });

  test('the reply function is the one the functions export', () {
    expect(
      File('functions/src/index.ts').readAsStringSync(),
      contains('export { ${SupportAdminModule.replyFunction} }'),
    );
  });
}
