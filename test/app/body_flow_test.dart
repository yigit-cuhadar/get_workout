import 'package:bloc_test/bloc_test.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/body/domain/body_photo_sync.dart';
import 'package:get_workout/features/body/domain/body_repository.dart';
import 'package:get_workout/features/body/domain/measurement_summary.dart';
import 'package:get_workout/features/body/domain/body_usecases.dart';
import 'package:get_workout/features/body/presentation/body_chart_cubit.dart';
import 'package:get_workout/features/body/presentation/body_list_cubit.dart';
import 'package:get_workout/features/body/presentation/body_page.dart';
import 'package:get_workout/features/body/presentation/measurement_day_cubit.dart';
import 'package:get_workout/features/body/presentation/measurement_summary_cubit.dart';
import 'package:get_workout/features/body/presentation/measurement_summary_page.dart';
import 'package:get_workout/features/body/presentation/weight_form_cubit.dart';
import 'package:get_workout/features/body/presentation/widgets/pose_camera.dart';
import 'package:get_workout/features/cardio/presentation/cardio_list_cubit.dart';
import 'package:get_workout/features/profile/domain/profile_usecases.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/progress/domain/measurement_prompt.dart';
import 'package:get_workout/features/progress/presentation/measurement_prompt_cubit.dart';
import 'package:get_workout/features/progress/presentation/progress_body_cubit.dart';
import 'package:get_workout/features/progress/presentation/progress_strength_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:mocktail/mocktail.dart';

import '../features/body/body_fakes.dart';
import '../features/body/fake_camera.dart';
import 'training_world.dart';
import '../fake_analytics.dart';

import 'package:get_workout/features/programs/domain/program_usecases.dart';

import '../features/programs/fixtures.dart' show FixedPremium;

/// Entries in memory whose stream follows every write.
class _LiveBodyRepository extends FakeBodyRepository {
  final _live = LiveData();

  @override
  Stream<List<BodyEntry>> watchEntries(String uid) => _live.watch(
    () => entries.values.toList()..sort((a, b) => b.date.compareTo(a.date)),
  );

  @override
  Future<Result<Confirmation>> addEntry(String uid, BodyEntry entry) async {
    final result = await super.addEntry(uid, entry);
    _live.changed();
    return result;
  }
}

class _StrengthStandIn extends MockCubit<ProgressStrengthState>
    implements ProgressStrengthCubit {}

class _PromptStandIn extends MockCubit<MeasurementPrompt?>
    implements MeasurementPromptCubit {}

class _CardioStandIn extends MockCubit<CardioListState>
    implements CardioListCubit {}

class _ChartStandIn extends MockCubit<BodyChartState>
    implements BodyChartCubit {}

void main() {
  setUp(() {
    CameraPlatform.instance = FakeCameraPlatform([backCamera, frontCamera]);
  });

  /// The body feature over in-memory entries and photos; the Progress
  /// tab's strength, cardio and measurement prompt and the Body page's
  /// chart are stand-ins.
  TrainingWorld world(_LiveBodyRepository entries) => TrainingWorld(
    exercises: const [],
    profile: UserProfile(
      onboardingCompletedAt: DateTime(2026),
      sex: Sex.male,
      weightKg: 81.5,
    ),
  );

  void registerBody(
    TrainingWorld world,
    _LiveBodyRepository entries,
    FakePhotoStore store,
  ) {
    final sync = BodyPhotoSync(FakeBackupQueue(), store, FakeBackup(), entries);
    final syncWeight = syncProfileWeight(entries, world.profiles);
    final save = SaveBodyEntry(
      entries,
      store,
      sync,
      syncWeight,
      clock: () => world.now,
    );
    final list = BodyListCubit(
      watchAuthUser: world.watchUser,
      watchEntries: WatchBodyEntries(entries),
      watchRejectedWrites: WatchRejectedBodyWrites(entries),
      watchProfile: WatchProfile(world.profiles),
      watchPremium: const WatchPremium(FixedPremium(true)),
      findPhotos: FindBodyPhotos(store),
      restorePhoto: RestoreBodyPhoto(sync),
      reconcilePhotos: ReconcileBodyPhotos(sync),
      deleteEntry: DeleteBodyEntry(entries, store, sync, syncWeight),
    );
    world.own(list);
    final cardio = _CardioStandIn();
    when(() => cardio.state)
        .thenReturn(const CardioListState(status: CardioListStatus.ready));
    when(() => cardio.firstWeekday).thenReturn(DateTime.monday);
    sl
      ..registerSingleton<BodyListCubit>(list)
      ..registerSingleton<CardioListCubit>(cardio)
      ..registerFactory(() => ProgressBodyCubit(bodyList: list))
      ..registerFactory<ProgressStrengthCubit>(() {
        final cubit = _StrengthStandIn();
        when(() => cubit.state).thenReturn(
          const ProgressStrengthState(status: ProgressStrengthStatus.ready),
        );
        return cubit;
      })
      ..registerFactory<MeasurementPromptCubit>(() {
        final cubit = _PromptStandIn();
        when(() => cubit.state).thenReturn(null);
        return cubit;
      })
      ..registerFactoryParam<BodyChartCubit, int, void>((_, _) {
        final cubit = _ChartStandIn();
        when(() => cubit.state)
            .thenReturn(BodyChartState(from: world.now, to: world.now));
        return cubit;
      })
      ..registerFactoryParam<WeightFormCubit, WeightFormSetup, WeightUnit>(
        (setup, unit) => WeightFormCubit(
          analytics: fakeAnalytics(),
          setup: setup,
          saveEntry: save,
          newEntryId: NewBodyEntryId(entries),
          getCurrentUser: world.currentUser,
          watchAuthUser: world.watchUser,
          unit: unit,
          clock: () => world.now,
        ),
      )
      ..registerFactoryParam<MeasurementDayCubit, MeasurementDaySetup, void>(
        (setup, _) => MeasurementDayCubit(
          analytics: fakeAnalytics(),
          setup: setup,
          saveEntry: save,
          newEntryId: NewBodyEntryId(entries),
          discardCapture: DiscardCapture(store),
          watchEntries: WatchBodyEntries(entries),
          restorePhoto: RestoreBodyPhoto(sync),
          getCurrentUser: world.currentUser,
          watchAuthUser: world.watchUser,
          clock: () => world.now,
        ),
      )
      ..registerFactoryParam<MeasurementSummaryCubit, String?, void>(
        (id, _) => MeasurementSummaryCubit(
          afterId: id,
          watchAuthUser: world.watchUser,
          watchEntries: WatchBodyEntries(entries),
          watchProfile: WatchProfile(world.profiles),
          watchPremium: const WatchPremium(FixedPremium(true)),
          findBaseline: const FindBaseline(),
          restorePhoto: RestoreBodyPhoto(sync),
        ),
      );
  }

  Future<TrainingWorld> start(
    WidgetTester tester,
    _LiveBodyRepository entries, {
    FakePhotoStore? photos,
  }) async {
    final app = world(entries);
    await app.start(
      tester,
      registerMore: (world) =>
          registerBody(world, entries, photos ?? FakePhotoStore()),
    );
    await openTab(tester, 'Progress');
    return app;
  }

  testWidgets('a weight logged from Progress shows there and on Body', (
    tester,
  ) async {
    final entries = _LiveBodyRepository();
    final app = await start(tester, entries);
    expect(find.text('No weigh-ins yet'), findsOneWidget);

    await tapText(tester, 'Log weight');
    // The ruler starts at the profile weight.
    await tapOn(tester, find.widgetWithText(ForgeButton, 'Save'));

    final entry = entries.entries.values.single;
    expect(entry.weightKg, 81.5);
    expect(entry.date, flowStart);
    expect(find.text('No weigh-ins yet'), findsNothing);
    expect(find.textContaining('81.5'), findsWidgets);

    await tapText(tester, 'Body');
    expect(find.byType(BodyPage), findsOneWidget);
    expect(find.textContaining('81.5'), findsWidgets);

    await app.stop(tester);
  });

  testWidgets('a weight dragged on the ruler is the one saved', (tester) async {
    final entries = _LiveBodyRepository();
    final app = await start(tester, entries);

    await tapText(tester, 'Log weight');
    await dragRuler(tester, wholeNumbers: 2);
    expect(tester.widget<NumberPicker>(find.byType(NumberPicker)).value, 83.5);
    await tapOn(tester, find.widgetWithText(ForgeButton, 'Save'));

    expect(entries.entries.values.single.weightKg, 83.5);
    expect(find.textContaining('83.5'), findsWidgets);

    await app.stop(tester);
  });

  testWidgets('a measurement day steps through to its summary', (tester) async {
    ignoreOverflows();
    final entries = _LiveBodyRepository();
    final app = await start(tester, entries);

    await tapText(tester, 'Measurement day');
    expect(find.text('Step 1 of 3 · Weight'), findsOneWidget);
    await tapText(tester, 'Next · measurements');
    expect(find.text('Step 2 of 3 · Measurements'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(ListRow, 'Waist'),
        matching: find.byType(TextField),
      ),
      '88',
    );
    await tapText(tester, 'Next · photos');
    expect(find.text('Step 3 of 3 · Photos'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(ForgeButton, 'Save'));

    final entry = entries.entries.values.single;
    expect(entry.weightKg, 81.5);
    expect(entry.measurements, {BodyMeasurement.waist: 88});
    expect(find.byType(MeasurementSummaryPage), findsOneWidget);
    expect(app.front, '/progress/body/summary/${entry.id}');

    await app.stop(tester);
  });

  testWidgets('a measurement photo is shown on its tile, kept on save and '
      'shown on the summary', (tester) async {
    final entries = _LiveBodyRepository();
    ignoreOverflows();
    final photos = FakePhotoStore();
    final app = await start(tester, entries, photos: photos);

    await tapText(tester, 'Measurement day');
    await tapText(tester, 'Next · measurements');
    await tapText(tester, 'Next · photos');
    await tapText(tester, 'Front');
    expect(find.byType(PoseCamera), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Take photo'));

    expect(find.byType(PoseCamera), findsNothing);
    expect(find.text('Add photo'), findsNWidgets(3));
    expect(fileImage('/tmp/0.jpg'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(ForgeButton, 'Save'));

    final entry = entries.entries.values.single;
    final path = entry.photos[PhotoPose.front]!;
    expect(entry.photos.keys, [PhotoPose.front]);
    expect(photos.files[path], 'local/$path');
    expect(find.byType(MeasurementSummaryPage), findsOneWidget);
    expect(fileImage('local/$path'), findsOneWidget);

    await app.stop(tester);
  });
}

/// The test font draws every glyph a full em wide, which overflows the
/// measurement day's number boxes' "Left" and "Right"; real fonts fit.
void ignoreOverflows() {
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) {
      onError!(details);
    }
  };
  addTearDown(() => FlutterError.onError = onError);
}

/// Drags the ruler on screen [wholeNumbers] to the left, toward larger
/// values, and lets go at rest so it settles on the step it was dragged to.
Future<void> dragRuler(WidgetTester tester, {required int wholeNumbers}) async {
  final ruler = tester.getRect(find.byType(NumberPicker));
  final unit = ruler.width / NumberPicker.rulerSpan;
  final gesture = await tester.startGesture(
    ruler.bottomCenter - const Offset(0, 20),
  );
  // The move that wins the gesture moves nothing.
  await gesture.moveBy(const Offset(-kTouchSlop - 1, 0));
  await tester.pump(const Duration(milliseconds: 16));
  for (var i = 0; i < wholeNumbers * 4; i++) {
    await gesture.moveBy(Offset(-unit / 4, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  // Still for longer than a fling's samples count.
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await settle(tester);
}

/// The image of the photo [file].
Finder fileImage(String file) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is FileImage &&
      (widget.image as FileImage).file.path == file,
);
