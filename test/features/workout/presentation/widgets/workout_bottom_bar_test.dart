import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/rest_track.dart';
import 'package:get_workout/features/workout/presentation/widgets/workout_bottom_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late List<String> calls;
  setUp(() => calls = []);

  Future<void> pump(
    WidgetTester tester,
    Widget bar, {
    double width = 390,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppPreset.slate.lightTheme(),
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(bottom: 34),
        ),
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(width: width, child: bar),
          ),
        ),
      ),
    ),
  );

  RestBar rest({String next = 'Next: set 4'}) => RestBar(
    time: '1:58',
    progress: 0.02,
    next: next,
    values: '22.5 kg × 8',
    addTimeLabel: '+15 s',
    onAddTime: () => calls.add('add'),
    skipLabel: 'Skip',
    onSkip: () => calls.add('skip'),
  );

  testWidgets('the rest, more of it and its end', (tester) async {
    await pump(tester, rest());
    expect(find.text('1:58'), findsOneWidget);
    expect(find.text('22.5 kg × 8'), findsOneWidget);
    expect(tester.widget<RestTrack>(find.byType(RestTrack)).progress, 0.02);
    await tester.tap(find.text('+15 s'));
    await tester.tap(find.text('Skip'));
    expect(calls, ['add', 'skip']);
    // Clear of the home indicator.
    expect(
      tester.getBottomLeft(find.text('Skip')).dy,
      lessThan(tester.getBottomLeft(find.byType(RestBar)).dy - 34),
    );

    await pump(
      tester,
      const RestBar.over(time: '0:00', over: 'Rest over', next: 'Next: set 4'),
    );
    expect(find.text('Rest over'), findsOneWidget);
    expect(find.text('Next: set 4'), findsOneWidget);
    expect(find.byType(ForgeButton), findsNothing);
  });

  testWidgets('large text or a narrow phone puts the rest\'s buttons under '
      'it', (tester) async {
    double under() =>
        tester.getCenter(find.text('Skip')).dy -
        tester.getCenter(find.text('1:58')).dy;
    // The test font is about twice as wide as the app's.
    await pump(tester, rest(), width: 560);
    expect(under().abs(), lessThan(1));
    for (final (width, scale) in [(390.0, 1.5), (320.0, 1.0), (320.0, 3.1)]) {
      await pump(tester, rest(), width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(under(), greaterThan(30));
    }
    // One that would be cut off beside the buttons is told whole.
    const press = 'Next: Dumbbell Shoulder Press';
    await pump(tester, rest(next: press), width: 560);
    expect(under(), greaterThan(30));
    expect(
      tester.renderObject<RenderParagraph>(find.text(press)).didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('the stopwatch pauses and stops', (tester) async {
    StopwatchBar bar({required double? progress}) => StopwatchBar(
      time: '0:27',
      status: 'Running',
      detail: 'Plank · set 2 · goal 45 s',
      progress: progress,
      paused: false,
      pauseLabel: 'Pause',
      onPause: () => calls.add('pause'),
      stopLabel: 'Stop',
      onStop: () => calls.add('stop'),
    );
    await pump(tester, bar(progress: 0.6));
    await tester.tap(find.text('Pause'));
    await tester.tap(find.text('Stop'));
    expect(calls, ['pause', 'stop']);
    expect(find.byType(RestTrack), findsOneWidget);

    await pump(tester, bar(progress: null), width: 320, textScale: 3.1);
    expect(tester.takeException(), isNull);
    expect(find.byType(RestTrack), findsNothing);
  });

  testWidgets('Finish workout', (tester) async {
    await pump(
      tester,
      FinishBar(
        label: 'Finish workout',
        loading: false,
        onFinish: () => calls.add('finish'),
      ),
    );
    await tester.tap(find.text('Finish workout'));
    expect(calls, ['finish']);
  });
}
