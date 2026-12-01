import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/data/exercise_thumbnail_renderer.dart';
import 'package:get_workout/features/exercises/data/exercise_thumbnail_repository.dart';
import 'package:get_workout/features/exercises/data/thumbnail_cache.dart';
import 'package:get_workout/features/exercises/domain/exercise.dart';
import 'package:get_workout/features/exercises/domain/exercise_animation.dart';
import 'package:get_workout/features/exercises/domain/exercise_repository.dart';
import 'package:get_workout/features/exercises/domain/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';

class MockExerciseRepository extends Mock implements ExerciseRepository {}

class FakeRenderer implements ThumbnailRenderer {
  final drawn = <(String, Sex)>[];
  bool fails = false;

  @override
  Future<Uint8List> render(
    ExerciseAnimation animation,
    Exercise exercise,
    Sex sex,
    ThumbnailStyle style,
  ) async {
    if (fails) throw StateError('no gpu');
    drawn.add((exercise.id, sex));
    return Uint8List.fromList([drawn.length]);
  }
}

ExerciseAnimation animation(String hash) =>
    ExerciseAnimation(recipe: const {}, kits: const {}, contentHash: hash);

const style = ThumbnailStyle(
  pixels: 156,
  base: 1,
  main: 2,
  secondary: 3,
  parts: {'gear': 4},
);

void main() {
  late Directory directory;
  late MockExerciseRepository exercises;
  late FakeRenderer renderer;
  late ExerciseThumbnailRepositoryImpl repository;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('thumbnails');
    exercises = MockExerciseRepository();
    renderer = FakeRenderer();
    repository = ExerciseThumbnailRepositoryImpl(
      exercises: exercises,
      cache: ThumbnailCache(() async => directory),
      renderer: renderer,
    );
    when(() => exercises.getStoredAnimation('ex_a'))
        .thenAnswer((_) async => Ok(animation('h1')));
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Future<Uint8List?> thumbnail({
    Exercise? of,
    Sex sex = Sex.male,
    ThumbnailStyle as = style,
  }) async =>
      (await repository.thumbnail(of ?? exercise('ex_a'), sex, as)).valueOrNull;

  List<String> files() => [
    for (final file in directory.listSync()) file.uri.pathSegments.last,
  ];

  test('draws once, then answers from the file', () async {
    final first = await thumbnail();
    final second = await thumbnail();

    expect(first, Uint8List.fromList([1]));
    expect(second, first);
    expect(renderer.drawn, [('ex_a', Sex.male)]);
    expect(files(), hasLength(1));
  });

  test('a changed recipe draws again and removes the old file', () async {
    await thumbnail();
    when(() => exercises.getStoredAnimation('ex_a'))
        .thenAnswer((_) async => Ok(animation('h2')));

    expect(await thumbnail(), Uint8List.fromList([2]));
    expect(files(), hasLength(1));
  });

  test('another body draws again and removes the old file', () async {
    await thumbnail();

    expect(await thumbnail(sex: Sex.female), Uint8List.fromList([2]));
    expect(renderer.drawn.last, ('ex_a', Sex.female));
    expect(files(), hasLength(1));
  });

  test('a changed style or muscle draws again', () async {
    await thumbnail();
    await thumbnail(
      as: const ThumbnailStyle(
        pixels: 156,
        base: 9,
        main: 2,
        secondary: 3,
        parts: {'gear': 4},
      ),
    );
    await thumbnail(of: exercise('ex_a', main: [Muscle.lat]));

    expect(renderer.drawn, hasLength(3));
  });

  test('the key is the same on every call', () {
    final a = exercise('ex_a');

    expect(
      ExerciseThumbnailRepositoryImpl.keyOf('h1', a, style),
      ExerciseThumbnailRepositoryImpl.keyOf('h1', a, style),
    );
    expect(
      ExerciseThumbnailRepositoryImpl.keyOf('h1', a, style),
      isNot(ExerciseThumbnailRepositoryImpl.keyOf('h2', a, style)),
    );
  });

  test('no animation is no thumbnail, drawn nowhere', () async {
    when(() => exercises.getStoredAnimation('ex_b'))
        .thenAnswer((_) async => const Ok(null));

    final result = await repository.thumbnail(
      exercise('ex_b'),
      Sex.male,
      style,
    );

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isNull);
    expect(renderer.drawn, isEmpty);
  });

  test('a custom exercise is not even looked up', () async {
    final result = await repository.thumbnail(
      exercise('${Exercise.customIdPrefix}abc'),
      Sex.male,
      style,
    );

    expect(result.valueOrNull, isNull);
    verifyNever(() => exercises.getStoredAnimation(any()));
  });

  test('a failed read or draw is a failure and stores nothing', () async {
    when(() => exercises.getStoredAnimation('ex_b'))
        .thenAnswer((_) async => const Err(NetworkFailure()));
    final unread = await repository.thumbnail(
      exercise('ex_b'),
      Sex.male,
      style,
    );
    renderer.fails = true;
    final undrawn = await repository.thumbnail(
      exercise('ex_a'),
      Sex.male,
      style,
    );

    expect(unread.failureOrNull, isA<NetworkFailure>());
    expect(undrawn.isOk, isFalse);
    expect(files(), isEmpty);
  });
}
