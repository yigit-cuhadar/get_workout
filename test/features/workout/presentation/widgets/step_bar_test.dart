import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/rest_track.dart';
import 'package:get_workout/features/workout/presentation/widgets/step_bar.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _rest = StepBarRest(time: '1:12', progress: 0.4);

void main() {
  late List<Object> calls;
  setUp(() => calls = []);

  StepBar bar({
    bool atLeast = false,
    bool atMost = false,
    bool alone = false,
    StepBarRest? rest = _rest,
  }) => StepBar(
    step: 2.5,
    onStep: calls.add,
    atLeast: atLeast,
    atMost: atMost,
    logLabel: 'Log',
    onLog: () => calls.add('log'),
    other: alone
        ? null
        : StepBarOther(label: 'Reps', onPressed: () => calls.add('other')),
    rest: rest,
  );

  Future<void> pump(
    WidgetTester tester,
    StepBar bar, {
    double width = 390,
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
    FocusNode? focus,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppPreset.slate.lightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: KeyboardDismissal(child: child!),
        ),
      ),
      home: Scaffold(
        body: Column(
          children: [
            if (focus != null) TextField(focusNode: focus),
            SizedBox(width: width, child: bar),
          ],
        ),
      ),
    ),
  );

  final minus = find.byWidgetPredicate(
    (w) => w is ForgeIcon && w.icon == ForgeIcons.remove,
  );
  final plus = find.byWidgetPredicate(
    (w) => w is ForgeIcon && w.icon == ForgeIcons.add,
  );

  testWidgets('steps, the other value and Log leave the keyboard open', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await pump(tester, bar(), focus: focus);
    focus.requestFocus();
    await tester.pump();
    await tester.tap(minus);
    await tester.tap(plus);
    await tester.tap(find.text('Reps'));
    await tester.tap(find.text('Log'));
    // Between the buttons too.
    await tester.tap(find.text('1:12'));
    await tester.pump();
    expect(calls, [-1, 1, 'other', 'log']);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('taps faster than the page rebuilds all count', (tester) async {
    await pump(tester, bar());
    await tester.tap(plus);
    await tester.tap(plus);
    await tester.tap(plus);
    expect(calls, [1, 1, 1]);
  });

  testWidgets('no step past the bounds', (tester) async {
    await pump(tester, bar(atLeast: true));
    await tester.tap(minus);
    await tester.tap(plus);
    await pump(tester, bar(atMost: true));
    await tester.tap(plus);
    await tester.tap(minus);
    expect(calls, [1, -1]);
  });

  testWidgets('the line and time are the rest\'s, gone without one', (
    tester,
  ) async {
    await pump(tester, bar());
    expect(tester.widget<RestTrack>(find.byType(RestTrack)).progress, 0.4);
    await pump(tester, bar(rest: null));
    expect(find.byType(RestTrack), findsNothing);
    expect(find.text('1:12'), findsNothing);
  });

  testWidgets('a set of one value has no other', (tester) async {
    await pump(tester, bar(alone: true));
    expect(find.text('Reps'), findsNothing);
  });

  testWidgets('large text and a narrow phone give it two lines', (
    tester,
  ) async {
    double logUnderStep() =>
        tester.getCenter(find.text('Log')).dy - tester.getCenter(plus).dy;
    await pump(tester, bar());
    expect(logUnderStep(), 0);
    for (final (width, scale) in [(390.0, 1.5), (320.0, 1.0), (320.0, 3.1)]) {
      await pump(tester, bar(), width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(logUnderStep(), greaterThan(40));
      await tester.tap(find.text('Log'));
      expect(calls.removeLast(), 'log');
    }
  });

  testWidgets('right to left, Log is at the left', (tester) async {
    await pump(tester, bar(), direction: TextDirection.rtl);
    expect(
      tester.getCenter(find.text('Log')).dx,
      lessThan(tester.getCenter(minus).dx),
    );
  });
}
