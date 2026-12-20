import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/store_capture/capture_handshake.dart';

void main() {
  late Directory dir;
  late CaptureHandshake handshake;

  File file(String name) => File('${dir.path}/$name');

  setUp(() {
    dir = Directory(
      '${Directory.systemTemp.createTempSync('capture').path}/$captureFolder',
    );
    handshake = CaptureHandshake(
      dir,
      poll: const Duration(milliseconds: 5),
      timeout: const Duration(seconds: 2),
    );
  });

  tearDown(() => dir.parent.deleteSync(recursive: true));

  /// Answers the next request the way `tool/store/capture.sh` does.
  Future<String> host() async {
    while (!file('ready').existsSync()) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final name = file('ready').readAsStringSync();
    File('${dir.path}/shot.part')
      ..writeAsStringSync('$name\n')
      ..renameSync('${dir.path}/shot');
    return name;
  }

  test("the host's run is taken once, the file deleted", () async {
    dir.createSync(recursive: true);
    file('run').writeAsStringSync('plan,today\n');
    expect(await handshake.takeRun(), 'plan,today');
    expect(file('run').existsSync(), isFalse);
    expect(await handshake.takeRun(), isNull);
  });

  test('without a folder or with an empty run there is none', () async {
    expect(await handshake.takeRun(), isNull);
    dir.createSync(recursive: true);
    file('run').writeAsStringSync('  ');
    expect(await handshake.takeRun(), isNull);
  });

  test('writes the uid, creating the folder', () async {
    await handshake.writeUid('u1');
    expect(file('uid').readAsStringSync(), 'u1');
    expect(file('uid.part').existsSync(), isFalse);
  });

  test('writes the rest end in whole seconds since the epoch', () async {
    await handshake.writeRestEnd(
      DateTime.fromMillisecondsSinceEpoch(1797500000999, isUtc: true),
    );
    expect(file('rest_end').readAsStringSync(), '1797500000');
  });

  test('a request waits for the host to answer its name', () async {
    var answered = false;
    final request = handshake.request('today').then((_) => answered = true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(answered, isFalse);
    expect(await host(), 'today');
    await request;
    expect(answered, isTrue);
  });

  test('the last answer does not answer the next request', () async {
    final first = handshake.request('plan');
    await host();
    await first;
    var answered = false;
    final next = handshake.request('today').then((_) => answered = true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(answered, isFalse);
    expect(file('ready').readAsStringSync(), 'today');
    await host();
    await next;
  });

  test('without an answer the request times out', () async {
    final quick = CaptureHandshake(
      dir,
      poll: const Duration(milliseconds: 5),
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(quick.request('lock'), throwsA(isA<TimeoutException>()));
  });

  test('a failure is written as an error request on one line', () async {
    await handshake.fail(StateError('Not\non screen'));
    expect(file('ready').readAsStringSync(), 'error Bad state: Not on screen');
  });
}
