import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:get_workout/features/exercises/domain/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/domain/exercise_usecases.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_thumbnail_cubit.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';

class MockGetExerciseThumbnail extends Mock implements GetExerciseThumbnail {}

class MockBodyModelCubit extends MockCubit<BodyModelState>
    implements BodyModelCubit {}

const style = ThumbnailStyle(
  pixels: 156,
  base: 1,
  main: 2,
  secondary: 3,
  parts: {},
);
const darkStyle = ThumbnailStyle(
  pixels: 156,
  base: 9,
  main: 2,
  secondary: 3,
  parts: {},
);

void main() {
  final body = Model3D.fromMesh(
    partNames: ['body'],
    positions: Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1, 0]),
    normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1]),
    vertexParts: Uint16List(3),
    indices: Uint16List.fromList([0, 1, 2]),
  );
  final a = exercise('ex_a'), b = exercise('ex_b'), c = exercise('ex_c');

  late MockGetExerciseThumbnail getThumbnail;
  late MockBodyModelCubit bodyModel;
  late StreamController<BodyModelState> bodyChanges;
  // One completer per call, in the order the cubit asks.
  late List<(ThumbnailRequest, Completer<Result<Uint8List?>>)> calls;

  setUpAll(
    () => registerFallbackValue((exercise: a, sex: Sex.male, style: style)),
  );

  setUp(() {
    getThumbnail = MockGetExerciseThumbnail();
    bodyModel = MockBodyModelCubit();
    bodyChanges = StreamController<BodyModelState>.broadcast();
    addTearDown(bodyChanges.close);
    calls = [];
    when(bodyModel.load).thenAnswer((_) async {});
    whenListen(
      bodyModel,
      bodyChanges.stream,
      initialState: BodyModelReady(body, Sex.male),
    );
    when(() => getThumbnail(any())).thenAnswer((invocation) {
      final completer = Completer<Result<Uint8List?>>();
      calls.add((
        invocation.positionalArguments.single as ThumbnailRequest,
        completer,
      ));
      return completer.future;
    });
  });

  ExerciseThumbnailCubit build({int concurrency = 2}) {
    final cubit = ExerciseThumbnailCubit(
      getThumbnail: getThumbnail,
      body: bodyModel,
      pause: () async {},
      concurrency: concurrency,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> finish(int call, Uint8List? png) async {
    calls[call].$2.complete(Ok(png));
    await pumpEventQueue();
  }

  final png = Uint8List.fromList([1, 2, 3]);

  test('draws a watched exercise on the user\'s body and keeps it', () async {
    final cubit = build()..watch(a, style);

    expect(calls.single.$1, (exercise: a, sex: Sex.male, style: style));
    expect(cubit.state.images, isEmpty);
    verify(bodyModel.load).called(1);

    await finish(0, png);

    expect(cubit.state.images, {'ex_a': png});
  });

  test('an exercise without animation is kept as null', () async {
    final cubit = build()..watch(a, style);

    await finish(0, null);

    expect(cubit.state.images.containsKey('ex_a'), isTrue);
    expect(cubit.state.images['ex_a'], isNull);
  });

  test('never draws an exercise twice, however many rows ask', () async {
    final cubit = build()
      ..watch(a, style)
      ..watch(a, style);
    await finish(0, png);
    cubit
      ..watch(a, style)
      ..unwatch('ex_a')
      ..unwatch('ex_a')
      ..watch(a, style);
    await pumpEventQueue();

    expect(calls, hasLength(1));
  });

  test(
    'draws two at a time and the rest as those finish, oldest first',
    () async {
      build()
        ..watch(a, style)
        ..watch(b, style)
        ..watch(c, style);

      expect([for (final call in calls) call.$1.exercise.id], ['ex_a', 'ex_b']);

      await finish(1, png);

      expect(
        [for (final call in calls) call.$1.exercise.id],
        ['ex_a', 'ex_b', 'ex_c'],
      );
    },
  );

  test('a row gone before its turn is not drawn', () async {
    build(concurrency: 1)
      ..watch(a, style)
      ..watch(b, style)
      ..watch(c, style)
      ..unwatch('ex_b');
    await finish(0, png);

    expect([for (final call in calls) call.$1.exercise.id], ['ex_a', 'ex_c']);
  });

  test('waits for the body, then draws what is watched', () async {
    whenListen(
      bodyModel,
      bodyChanges.stream,
      initialState: const BodyModelLoading(),
    );
    build().watch(a, style);
    expect(calls, isEmpty);

    bodyChanges.add(BodyModelReady(body, Sex.female));
    await pumpEventQueue();

    expect(calls.single.$1.sex, Sex.female);
  });

  test('another body discards the pictures and draws the rows again', () async {
    final cubit = build()..watch(a, style);
    await finish(0, png);

    bodyChanges.add(BodyModelReady(body, Sex.female));
    await pumpEventQueue();

    expect(cubit.state.images, isEmpty);
    expect(calls, hasLength(2));
    expect(calls[1].$1.sex, Sex.female);
  });

  test('a picture of the old body that arrives late is dropped', () async {
    final cubit = build()..watch(a, style);

    bodyChanges.add(BodyModelReady(body, Sex.female));
    await pumpEventQueue();
    await finish(0, png);

    expect(cubit.state.images, isEmpty);

    await finish(1, Uint8List.fromList([9]));

    expect(cubit.state.images, {
      'ex_a': Uint8List.fromList([9]),
    });
  });

  test('another style draws the rows again', () async {
    final cubit = build()..watch(a, style);
    await finish(0, png);

    cubit.watch(b, darkStyle);

    expect(cubit.state.images, isEmpty);
    expect(calls[1].$1, (exercise: a, sex: Sex.male, style: darkStyle));
  });

  test('a failure leaves the square empty and is not retried', () async {
    final cubit = build()..watch(a, style);

    calls[0].$2.complete(const Err(NetworkFailure()));
    await pumpEventQueue();
    cubit.watch(a, style);
    await pumpEventQueue();

    expect(cubit.state.images, isEmpty);
    expect(calls, hasLength(1));
  });
}
