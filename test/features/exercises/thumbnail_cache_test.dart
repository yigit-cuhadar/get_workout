import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/exercises/data/thumbnail_cache.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';

void main() {
  late Directory directory;
  late ThumbnailCache cache;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('thumbnails');
    // Not made yet, as on a first run.
    cache = ThumbnailCache(() async => Directory('${directory.path}/cache'));
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Uint8List bytes(int value) => Uint8List.fromList([value, value]);

  List<String> files() => [
    for (final file in Directory('${directory.path}/cache').listSync())
      file.uri.pathSegments.last,
  ]..sort();

  test('reads what was written, under the id, body and key', () async {
    expect(await cache.read('ex_a', Sex.male, 'k'), isNull);

    await cache.write('ex_a', Sex.male, 'k', bytes(1));

    expect(await cache.read('ex_a', Sex.male, 'k'), bytes(1));
    expect(await cache.read('ex_a', Sex.female, 'k'), isNull);
    expect(await cache.read('ex_a', Sex.male, 'other'), isNull);
    expect(files(), ['ex_a.male.k.png']);
  });

  test('a new key or body replaces the exercise\'s old file', () async {
    await cache.write('ex_a', Sex.male, 'k1', bytes(1));
    await cache.write('ex_a', Sex.male, 'k2', bytes(2));
    expect(files(), ['ex_a.male.k2.png']);

    await cache.write('ex_a', Sex.female, 'k2', bytes(3));
    expect(files(), ['ex_a.female.k2.png']);
    expect(await cache.read('ex_a', Sex.male, 'k2'), isNull);
  });

  test('leaves other exercises alone, whose id starts the same', () async {
    await cache.write('ex_bench', Sex.male, 'k', bytes(1));
    await cache.write('ex_bench_press', Sex.male, 'k', bytes(2));
    await cache.write('ex_bench', Sex.male, 'k2', bytes(3));

    expect(files(), ['ex_bench.male.k2.png', 'ex_bench_press.male.k.png']);
  });

  test('leaves no partial file behind', () async {
    await cache.write('ex_a', Sex.male, 'k', bytes(1));

    expect(files().where((name) => name.endsWith('.part')), isEmpty);
  });
}
