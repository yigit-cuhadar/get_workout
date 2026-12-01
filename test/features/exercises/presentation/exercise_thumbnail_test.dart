import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/exercises/domain/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/domain/exercise_usecases.dart';
import 'package:get_workout/features/exercises/presentation/body_model_cubit.dart';
import 'package:get_workout/features/exercises/presentation/exercise_thumbnail_cubit.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_thumbnail.dart';
import 'package:get_workout/features/exercises/presentation/widgets/exercise_tile.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class MockBodyModelCubit extends MockCubit<BodyModelState>
    implements BodyModelCubit {}

class FakeThumbnails extends GetExerciseThumbnail {
  FakeThumbnails() : super(_Unused());

  final requests = <String, Completer<Result<Uint8List?>>>{};

  @override
  Future<Result<Uint8List?>> call(ThumbnailRequest params) =>
      (requests[params.exercise.id] = Completer()).future;
}

class _Unused implements ExerciseThumbnailRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

bool _isDumbbell(Widget widget) =>
    widget is ForgeIcon && widget.icon == ForgeIcons.fitnessCenter;

void main() {
  late FakeThumbnails thumbnails;
  late ExerciseThumbnailCubit cubit;

  setUp(() {
    thumbnails = FakeThumbnails();
    final bodyModel = MockBodyModelCubit();
    when(bodyModel.load).thenAnswer((_) async {});
    whenListen(
      bodyModel,
      const Stream<BodyModelState>.empty(),
      initialState: BodyModelReady(
        Model3D.fromMesh(
          partNames: ['body'],
          positions: Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1, 0]),
          normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1]),
          vertexParts: Uint16List(3),
          indices: Uint16List.fromList([0, 1, 2]),
        ),
        Sex.male,
      ),
    );
    cubit = ExerciseThumbnailCubit(
      getThumbnail: thumbnails,
      body: bodyModel,
      pause: () async {},
    );
    addTearDown(cubit.close);
  });

  Future<void> pumpRows(WidgetTester tester) => tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        theme: AppPreset.slate.lightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              ExerciseTile(exercise('ex_a', name: 'Bench Press')),
              ExerciseTile(
                exercise('ex_b', name: 'Pull-up'),
                selected: false,
                onSelect: () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<Uint8List> png(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawRect(
          const ui.Rect.fromLTWH(0, 0, 52, 52),
          ui.Paint()..color = const ui.Color(0xFF2E9E6B),
        );
        final image = await recorder.endRecording().toImage(52, 52);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return data!.buffer.asUint8List();
      }))!;

  testWidgets('a row shows an empty square at its start, then the picture', (
    tester,
  ) async {
    await pumpRows(tester);

    expect(find.byType(ExerciseThumbnail), findsNWidgets(2));
    expect(
      tester.getSize(find.byType(ExerciseThumbnail).first),
      const Size(52, 52),
    );
    expect(find.byType(Image), findsNothing);
    expect(find.byWidgetPredicate(_isDumbbell), findsNothing);
    // Before the name, in both the library row and the picker's.
    expect(
      tester.getTopLeft(find.byType(ExerciseThumbnail).first).dx,
      lessThan(tester.getTopLeft(find.text('Bench Press')).dx),
    );

    thumbnails.requests['ex_a']!.complete(Ok(await png(tester)));
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ExerciseThumbnail).first,
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an exercise without an animation keeps a dumbbell', (
    tester,
  ) async {
    await pumpRows(tester);

    thumbnails.requests['ex_b']!.complete(const Ok(null));
    await tester.pump();

    expect(find.byType(Image), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ExerciseThumbnail).last,
        matching: find.byWidgetPredicate(_isDumbbell),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ExerciseThumbnail).first,
        matching: find.byWidgetPredicate(_isDumbbell),
      ),
      findsNothing,
    );
  });
}
