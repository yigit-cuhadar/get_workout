import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/effort_chips.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _feel = [
  (label: 'Easy', meaning: '4+ left'),
  (label: 'Moderate', meaning: '2–3 left'),
  (label: 'Hard', meaning: '1 left'),
  (label: 'Max', meaning: '0 left'),
  (label: 'Failed', meaning: 'missed'),
];

Future<void> _pump(WidgetTester tester, Widget child, {double textScale = 1}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppPreset.slate.lightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Center(child: SizedBox(width: 330, child: child)),
          ),
        ),
      ),
    );

/// How many of [chips] are drawn on each line.
List<int> _lines(WidgetTester tester, List<EffortChip> chips) {
  final lines = <double, int>{};
  for (final chip in chips) {
    final y = tester
        .getTopLeft(
          find.ancestor(
            of: find.text(chip.meaning),
            matching: find.byType(Container),
          ),
        )
        .dy;
    lines[y] = (lines[y] ?? 0) + 1;
  }
  return lines.values.toList();
}

void main() {
  testWidgets('a tap chooses, a tap on the chosen one clears it', (
    tester,
  ) async {
    final chosen = <int?>[];
    await _pump(
      tester,
      EffortChips(chips: _feel, selected: 2, onSelected: chosen.add),
    );
    await tester.tap(find.text('Easy'));
    await tester.tap(find.text('1 left'));
    expect(chosen, [0, null]);
  });

  testWidgets('five on a line, more on two, three with large text', (
    tester,
  ) async {
    EffortChips chips(List<EffortChip> of) =>
        EffortChips(chips: of, selected: null, onSelected: (_) {});
    await _pump(tester, chips(_feel));
    expect(_lines(tester, _feel), [5]);
    final seven = [
      for (var i = 0; i < 7; i++) (label: '$i', meaning: '$i left'),
    ];
    await _pump(tester, chips(seven));
    expect(_lines(tester, seven), [4, 3]);
    await _pump(tester, chips(_feel), textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(_lines(tester, _feel), [3, 2]);
  });

  testWidgets('the longest text sets the size of all', (tester) async {
    const german = [
      (label: 'Leicht', meaning: '4+ übrig'),
      (label: 'Mittelschwer', meaning: '2–3 übrig'),
      (label: 'Schwer', meaning: '1 übrig'),
      (label: 'Max', meaning: '0 übrig'),
      (label: 'Nicht geschafft', meaning: 'abgebrochen'),
    ];
    await _pump(
      tester,
      EffortChips(chips: german, selected: 1, onSelected: (_) {}),
    );
    for (final texts in [
      german.map((chip) => chip.label),
      german.map((chip) => chip.meaning),
    ]) {
      final drawn = {
        for (final text in texts)
          tester.getRect(find.text(text)).height.toStringAsFixed(1),
      };
      expect(drawn, hasLength(1));
    }
  });

  testWidgets('are read as one choice', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      EffortChips(chips: _feel, selected: 2, onSelected: (_) {}),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Hard, 1 left')),
      isSemantics(
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a superset\'s exercises are asked together', (tester) async {
    var help = 0;
    final chosen = <(int, int?)>[];
    await _pump(
      tester,
      EffortAsk(
        question: 'How hard was the last set?',
        onHelp: () => help++,
        sets: [
          for (final (i, line) in ['A1 Curl', 'A2 Pushdown'].indexed)
            EffortAskSet(
              line: line,
              chips: EffortChips(
                chips: _feel,
                selected: null,
                onSelected: (step) => chosen.add((i, step)),
              ),
            ),
        ],
      ),
    );
    expect(find.text('A1 Curl'), findsOneWidget);
    await tester.tap(find.text('Max').last);
    await tester.tap(find.byType(ForgeIconButton));
    expect(chosen, [(1, 3)]);
    expect(help, 1);
  });
}
