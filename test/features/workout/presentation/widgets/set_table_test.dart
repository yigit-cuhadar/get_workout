import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_table.dart';

import '../../../../component_harness.dart';

void main() {
  testWidgets('a row per set, its effort and record as tags', (tester) async {
    await pumpComponent(
      tester,
      const SetTable(
        name: 'Bench Press',
        rows: [
          SetTableRow(label: 'W', values: '40 kg × 10'),
          SetTableRow(
            label: '1',
            values: '82.5 kg × 8',
            effort: 'RIR 2',
            record: true,
          ),
        ],
      ),
    );

    expect(find.text('40 kg × 10'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('RIR 2'), findsOneWidget);
    final record = tester.widget<ForgeTag>(
      find.widgetWithText(ForgeTag, 'record'),
    );
    expect(record.kind, ForgeTagKind.record);
    expect(record.icon, ForgeIcons.emojiEvents);
  });

  testWidgets('drops, notes, the type and the group letter', (tester) async {
    await pumpComponent(
      tester,
      const SetTable(
        name: 'Back Squat',
        group: 'A1',
        type: 'Weighted bodyweight',
        note: 'Belt on the top sets',
        rows: [
          SetTableRow(
            label: '4D',
            values: '82.5 kg × 6',
            effort: 'Failed',
            note: 'Paused at the bottom',
            drops: ['60 kg × 8', '40 kg × 10'],
          ),
        ],
      ),
    );

    for (final text in [
      'A1',
      'Weighted bodyweight',
      'Belt on the top sets',
      'Paused at the bottom',
      '60 kg × 8',
      'Drop 1',
      'Drop 2',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final drop = tester.widget<ForgeTag>(
      find.widgetWithText(ForgeTag, 'Drop 1'),
    );
    expect(drop.kind, ForgeTagKind.plain);
    // Under its set's values.
    expect(
      tester.getTopLeft(find.text('60 kg × 8')).dx,
      tester.getTopLeft(find.text('82.5 kg × 6')).dx,
    );
  });

  testWidgets('the edit form types values, adds a set and opens the menu', (
    tester,
  ) async {
    final weight = TextEditingController(text: '80');
    final reps = TextEditingController(text: '8');
    addTearDown(weight.dispose);
    addTearDown(reps.dispose);
    final typed = <String>[];
    var added = 0;
    var removed = 0;
    var toggled = 0;
    var options = 0;
    var effort = 0;
    await pumpComponent(
      tester,
      SetTable.edit(
        name: 'Bench Press',
        rows: [
          SetTableEditRow(
            label: '1',
            semanticLabel: 'Set 1',
            done: true,
            onToggle: () => toggled++,
            onOptions: (_) => options++,
            onEffort: () => effort++,
            effort: 'Moderate',
            inputs: [
              SetTableInput(
                label: 'Weight',
                controller: weight,
                onChanged: typed.add,
                wide: true,
              ),
              SetTableInput(
                label: 'Reps',
                controller: reps,
                onChanged: typed.add,
              ),
            ],
          ),
        ],
        menu: [
          ForgeMenuItem(
            label: 'Remove',
            onTap: () => removed++,
            destructive: true,
          ),
        ],
        onAddSet: () => added++,
      ),
    );

    final boxes = tester
        .widgetList<ForgeNumberField>(find.byType(ForgeNumberField))
        .map((box) => (box.unit, box.boxSize));
    expect(boxes, [(null, const Size(70, 34)), (null, const Size(50, 34))]);
    expect(find.text('Moderate'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '82.5');
    expect(typed, ['82.5']);

    await tester.tap(find.text('Add set'));
    expect(added, 1);

    await tester.tap(find.text('1'));
    await tester.longPress(find.text('1'));
    await tester.tap(find.text('Moderate'));
    expect((toggled, options, effort), (1, 1, 1));

    await tester.tap(find.bySemanticsLabel('Exercise options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(removed, 1);
  });

  testWidgets('a header with a count opens and closes the card', (
    tester,
  ) async {
    var toggled = 0;
    Widget table({required bool open}) => SetTable(
      name: 'Bench Press',
      count: '1 set',
      open: open,
      onToggle: () => toggled++,
      rows: const [SetTableRow(label: '1', values: '82.5 kg × 8')],
    );
    await pumpComponent(tester, table(open: false));

    expect(find.text('1 set'), findsOneWidget);
    expect(find.text('82.5 kg × 8'), findsNothing);
    await tester.tap(find.text('Bench Press'));
    expect(toggled, 1);

    await pumpComponent(tester, table(open: true));
    expect(find.text('82.5 kg × 8'), findsOneWidget);
  });

  testWidgets('a list shows two tables, + n more shows the rest in place', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      SingleChildScrollView(
        child: SetTableList(
          title: 'Your sets',
          tables: [
            for (final name in ['Bench Press', 'Row', 'Squat', 'Curl'])
              SetTable(
                name: name,
                rows: const [SetTableRow(label: '1', values: '80 kg × 8')],
              ),
          ],
        ),
      ),
    );

    expect(find.text('Your sets'), findsOneWidget);
    expect(find.text('Row'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
    expect(find.text('Curl'), findsNothing);

    await tester.tap(find.text('+ 2 more exercises'));
    await tester.pump();

    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Curl'), findsOneWidget);
    expect(find.textContaining('more exercise'), findsNothing);
  });

  testWidgets('a list of two or fewer has no + more', (tester) async {
    await pumpComponent(
      tester,
      const SetTableList(
        title: 'Your sets',
        tables: [
          SetTable(
            name: 'Bench Press',
            rows: [SetTableRow(label: '1', values: '80 kg × 8')],
          ),
        ],
      ),
    );

    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.textContaining('more exercise'), findsNothing);
  });

  testWidgets('one hidden table says + 1 more exercise', (tester) async {
    await pumpComponent(
      tester,
      const SetTableList(
        title: 'Your sets',
        tables: [
          SetTable(name: 'A', rows: []),
          SetTable(name: 'B', rows: []),
          SetTable(name: 'C', rows: []),
        ],
      ),
    );

    expect(find.text('+ 1 more exercise'), findsOneWidget);
  });

  testWidgets('a group is one table of a list; + more counts its '
      'exercises', (tester) async {
    SetTable table(String name, [String? group]) => SetTable(
      name: name,
      group: group,
      rows: const [SetTableRow(label: '1', values: '80 kg × 8')],
    );
    await pumpComponent(
      tester,
      SingleChildScrollView(
        child: SetTableList(
          title: 'Your sets',
          tables: [
            table('Squat'),
            SetTableGroup(
              title: 'Superset A · 3 rounds',
              tables: [table('Bench Press', 'A1'), table('Row', 'A2')],
            ),
            SetTableGroup(
              title: 'Circuit B · 2 rounds',
              tables: [
                table('Curl', 'B1'),
                table('Dip', 'B2'),
                table('Plank', 'B3'),
              ],
            ),
          ],
        ),
      ),
    );

    expect(find.text('Superset A · 3 rounds'), findsOneWidget);
    expect(find.text('Row'), findsOneWidget);
    expect(find.text('A2'), findsOneWidget);
    expect(find.text('Curl'), findsNothing);

    await tester.tap(find.text('+ 3 more exercises'));
    await tester.pump();

    expect(find.text('Circuit B · 2 rounds'), findsOneWidget);
    expect(find.text('Plank'), findsOneWidget);
  });
}
