import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/exercise_card.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_bubble.dart';

Future<void> _pump(WidgetTester tester, ExerciseCard card) => tester.pumpWidget(
  MaterialApp(
    theme: AppPreset.slate.lightTheme(),
    home: Scaffold(body: SingleChildScrollView(child: card)),
  ),
);

/// The set bubbles, not the group letters.
final _setBubbles = find.byWidgetPredicate((w) => w is SetBubble && !w.letter);

SetBubble _bubble(String label) =>
    SetBubble(label: label, semanticLabel: label, onTap: () {});

ExerciseCardSets _sets(
  List<String> working, {
  List<String> warmups = const [],
}) => ExerciseCardSets(
  warmups: [for (final l in warmups) _bubble(l)],
  working: [for (final l in working) _bubble(l)],
  add: SetBubble.add(semanticLabel: 'Add set', onTap: () {}),
);

void main() {
  testWidgets('collapsed: a tap opens the exercise, ⋯ its menu', (
    tester,
  ) async {
    var opened = 0;
    BuildContext? menuAt;
    await _pump(
      tester,
      ExerciseCard(
        optionsLabel: 'Exercise options',
        items: [
          ExerciseCardItem(
            name: 'Overhead Press',
            count: '0/3',
            progress: 0,
            onTap: () => opened++,
            onOptions: (button) => menuAt = button,
          ),
        ],
      ),
    );
    expect(find.text('0/3'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ForgeIconButton && widget.label == 'Exercise options',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Overhead Press'));
    await tester.tap(find.bySemanticsLabel('Exercise options'));
    expect(opened, 1);
    expect(menuAt, isNotNull);
  });

  testWidgets('open: its goal, last time, note and bubbles', (tester) async {
    await _pump(
      tester,
      ExerciseCard(
        form: ExerciseCardForm.open,
        optionsLabel: 'Exercise options',
        items: [
          ExerciseCardItem(
            name: 'Bench Press',
            count: '3/5',
            progress: 0.6,
            details: const ['Goal: 4 × 6–8', 'Use the flat bench'],
            sets: _sets(['1', '2', '3', '4'], warmups: ['W']),
            onOptions: (_) {},
          ),
        ],
      ),
    );
    expect(find.text('Goal: 4 × 6–8'), findsOneWidget);
    expect(find.text('Use the flat bench'), findsOneWidget);
    expect(_setBubbles, findsNWidgets(6));
  });

  testWidgets('a group shows its label and letters; open, a round grid', (
    tester,
  ) async {
    final selected = <int>[];
    await _pump(
      tester,
      ExerciseCard(
        form: ExerciseCardForm.open,
        group: 'Superset A',
        optionsLabel: 'Exercise options',
        items: [
          for (final (i, name) in ['Lateral Raise', 'Triceps Pushdown'].indexed)
            ExerciseCardItem(
              name: name,
              count: '0/3',
              progress: 0,
              letter: 'A${i + 1}',
              sets: _sets(['1', '2', '3']),
              onTap: () => selected.add(i),
              onOptions: (_) {},
            ),
        ],
      ),
    );
    expect(find.text('Superset A'), findsOneWidget);
    // Each letter leads its line and its row of bubbles.
    expect(find.text('A1'), findsNWidgets(2));
    expect(_setBubbles, findsNWidgets(8));
    // A round's bubbles share a column.
    final first = _setBubbles.at(0);
    final below = _setBubbles.at(4);
    expect(tester.getTopLeft(first).dx, tester.getTopLeft(below).dx);
    await tester.tap(find.text('Triceps Pushdown'));
    expect(selected, [1]);
  });

  testWidgets('lines: one short line each, no menu', (tester) async {
    await _pump(
      tester,
      ExerciseCard(
        form: ExerciseCardForm.line,
        optionsLabel: 'Exercise options',
        items: [
          ExerciseCardItem(
            name: 'Incline Dumbbell Press',
            count: '0/3',
            progress: 0,
            onOptions: (_) {},
          ),
        ],
      ),
    );
    expect(find.bySemanticsLabel('Exercise options'), findsNothing);
    expect(tester.getSize(find.byType(ExerciseCard)).height, lessThan(50));
  });

  testWidgets('wrapLine wraps each line but not its menu', (tester) async {
    final wrapped = <int>[];
    await _pump(
      tester,
      ExerciseCard(
        optionsLabel: 'Exercise options',
        wrapLine: (item, line) {
          wrapped.add(item);
          return KeyedSubtree(key: ValueKey('line $item'), child: line);
        },
        items: [
          for (final name in ['A', 'B'])
            ExerciseCardItem(
              name: name,
              count: '0/3',
              progress: 0,
              onOptions: (_) {},
            ),
        ],
      ),
    );
    expect(wrapped, [0, 1]);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('line 0')),
        matching: find.bySemanticsLabel('Exercise options'),
      ),
      findsNothing,
    );
  });

  testWidgets('collapsed with a summary: the line in place of the bar, a '
      'finished one checked, the question under it', (tester) async {
    ExerciseCardItem item(String letter, {required bool done}) =>
        ExerciseCardItem(
          name: 'Curl $letter',
          count: '3/3',
          progress: 1,
          letter: letter,
          allDone: done,
          summary: '14 × 11 · $letter',
          onOptions: (_) {},
        );
    await _pump(
      tester,
      ExerciseCard(
        optionsLabel: 'Exercise options',
        group: 'Superset A',
        items: [item('A1', done: true), item('A2', done: false)],
        effort: const Text('How hard?'),
      ),
    );
    expect(find.text('14 × 11 · A1'), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsNothing);
    expect(find.text('A1'), findsNothing);
    expect(find.text('A2'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('How hard?')).dy,
      greaterThan(tester.getBottomLeft(find.text('14 × 11 · A2')).dy),
    );
  });

  testWidgets('open: the rows across the card, the current exercise\'s letter '
      'filled', (tester) async {
    ExerciseCardItem item(String letter, {bool current = false}) =>
        ExerciseCardItem(
          name: 'Curl $letter',
          count: '0/3',
          progress: 0,
          letter: letter,
          current: current,
          onOptions: (_) {},
        );
    await _pump(
      tester,
      ExerciseCard(
        optionsLabel: 'Exercise options',
        form: ExerciseCardForm.open,
        group: 'Superset A',
        items: [item('A1', current: true), item('A2')],
        rows: const SizedBox(key: Key('rows'), height: 40),
        effort: const Text('How hard?'),
      ),
    );
    expect(
      tester.widgetList<SetBubble>(find.byType(SetBubble)).map((b) => b.done),
      [true, false],
    );
    // All of the card inside its 1.5px border.
    expect(
      tester.getSize(find.byKey(const Key('rows'))).width,
      tester.getSize(find.byType(ExerciseCard)).width - 3,
    );
    expect(find.text('How hard?'), findsOneWidget);
  });
}
