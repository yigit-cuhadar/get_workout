import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/programs/presentation/widgets/builder_row.dart';
import 'package:get_workout/l10n/app_localizations.dart';

import '../../../../component_harness.dart';

void main() {
  Widget list(
    List<BuilderRow> rows, {
    void Function(int from, int to)? onReorder,
  }) => CustomScrollView(
    slivers: [
      BuilderCard(
        sliver: SliverReorderableList(
          itemCount: rows.length,
          onReorderItem: onReorder ?? (_, _) {},
          itemBuilder: (_, index) =>
              KeyedSubtree(key: ValueKey(index), child: rows[index]),
        ),
      ),
    ],
  );

  testWidgets('a chip tap edits its value; the menu runs its actions', (
    tester,
  ) async {
    final edited = <String>[];
    var removed = 0;
    await pumpComponent(
      tester,
      list([
        BuilderRow(
          index: 0,
          name: 'Bench Press',
          values: [
            for (final (label, value) in [
              ('Sets', '4'),
              ('Reps', '6–8'),
              ('Rest', '2:00'),
            ])
              BuilderValue(
                label: label,
                value: value,
                onTap: () => edited.add(label),
              ),
          ],
          menu: [
            ForgeMenuItem(
              label: 'Remove',
              onTap: () => removed++,
              destructive: true,
            ),
          ],
          divided: false,
        ),
      ]),
    );

    await tester.tap(find.text('6–8'));
    await tester.tap(find.text('Rest'));
    expect(edited, ['Reps', 'Rest']);

    await tester.tap(find.bySemanticsLabel('Exercise options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(removed, 1);
  });

  testWidgets('a group carries the accent rule, its header on the first', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      list([
        for (final (i, name) in ['Lateral Raise', 'Triceps Pushdown'].indexed)
          BuilderRow(
            index: i,
            name: name,
            values: const [],
            menu: const [],
            grouped: true,
            divided: i == 0,
            groupHeader: i == 0 ? 'Superset · rest after both 1:30' : null,
          ),
      ]),
    );

    expect(find.text('Superset · rest after both 1:30'), findsOneWidget);
    final context = tester.element(find.text('Lateral Raise'));
    final accent = ForgeStyle.of(context).colors.accent;
    final rules = tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where(
          (d) =>
              d.border is BorderDirectional &&
              (d.border! as BorderDirectional).start.color == accent &&
              (d.border! as BorderDirectional).start.width == 3,
        );
    expect(rules, hasLength(2));
  });

  testWidgets('a chip is drawn 24px and takes taps across 44px', (
    tester,
  ) async {
    var taps = 0;
    await pumpComponent(
      tester,
      list([
        BuilderRow(
          index: 0,
          name: 'Bench Press',
          values: [
            BuilderValue(label: 'Sets', value: '4', onTap: () => taps++),
          ],
          menu: const [],
          divided: false,
        ),
      ]),
    );

    final chip = find.ancestor(
      of: find.text('Sets'),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxHeight == 24,
      ),
    );
    expect(tester.getSize(chip).height, 24);
    final rect = tester.getRect(chip);
    // The band leaves the layout as drawn: 4px under the name, 12px over
    // the row's end.
    expect(rect.top - tester.getRect(find.text('Bench Press')).bottom, 4);
    final row = tester.getRect(find.byType(BuilderRow));
    expect(row.bottom - rect.bottom, 12);
    await tester.tapAt(rect.topCenter - const Offset(0, 9));
    await tester.tapAt(rect.bottomCenter + const Offset(0, 9));
    expect(taps, 2);
    await tester.tapAt(rect.bottomCenter + const Offset(0, 11));
    expect(taps, 2);
  });

  testWidgets('where two bands meet, the nearer chip takes the tap', (
    tester,
  ) async {
    final edited = <String>[];
    await pumpComponent(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          child: list([
            BuilderRow(
              index: 0,
              name: 'Bench Press',
              values: [
                for (final label in ['Sets', 'Reps', 'Rest'])
                  BuilderValue(
                    label: label,
                    value: '10',
                    onTap: () => edited.add(label),
                  ),
              ],
              menu: const [],
              divided: false,
            ),
          ]),
        ),
      ),
    );

    // Two lines: Sets and Reps, then Rest under Sets.
    final sets = tester.getRect(find.text('Sets'));
    final rest = tester.getRect(find.text('Rest'));
    expect(rest.top, greaterThan(sets.bottom));
    final gapMiddle = (sets.bottom + rest.top) / 2;
    await tester.tapAt(Offset(sets.center.dx, gapMiddle - 4));
    await tester.tapAt(Offset(rest.center.dx, gapMiddle + 4));
    expect(edited, ['Sets', 'Rest']);
  });

  testWidgets('the issues show under the chips', (tester) async {
    await pumpComponent(
      tester,
      list([
        const BuilderRow(
          index: 0,
          name: 'Exercise unavailable',
          values: [],
          menu: [],
          issues: ['Replace it with another exercise.'],
        ),
      ]),
    );

    expect(find.text('Replace it with another exercise.'), findsOneWidget);
  });

  testWidgets('an unavailable item: danger name, help, ⋯, no handle', (
    tester,
  ) async {
    var replaced = 0;
    await pumpComponent(
      tester,
      list([
        BuilderRow.unavailable(
          index: 0,
          name: 'Unavailable exercise',
          help: 'No longer in the library. Replace or remove it.',
          menu: [
            ForgeMenuItem(
              label: 'Replace exercise',
              icon: ForgeIcons.sync,
              onTap: () => replaced++,
            ),
          ],
          divided: false,
        ),
      ]),
    );

    final context = tester.element(find.text('Unavailable exercise'));
    final colors = ForgeStyle.of(context).colors;
    expect(
      tester.widget<Text>(find.text('Unavailable exercise')).style!.color,
      colors.danger,
    );
    expect(
      find.text('No longer in the library. Replace or remove it.'),
      findsOneWidget,
    );
    expect(find.byType(ReorderableDragStartListener), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ForgeIcon && widget.icon == ForgeIcons.error,
      ),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Exercise options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace exercise'));
    await tester.pumpAndSettle();
    expect(replaced, 1);
  });

  testWidgets('the handle starts a drag across a 44px band', (tester) async {
    final moves = <(int, int)>[];
    await pumpComponent(
      tester,
      list([
        for (final (i, name) in ['Bench Press', 'Overhead Press'].indexed)
          BuilderRow(
            index: i,
            name: name,
            values: const [],
            menu: const [],
            divided: i > 0,
          ),
      ], onReorder: (from, to) => moves.add((from, to))),
    );
    final handle = find.byWidgetPredicate(
      (widget) => widget is ForgeIcon && widget.icon == ForgeIcons.dragHandle,
    );
    expect(tester.getSize(handle.first), const Size.square(20));
    // 12px right of the drawn handle, inside its band.
    final from = tester.getCenter(handle.first) + const Offset(12, 0);
    final gesture = await tester.startGesture(from);
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(moves, [(0, 1)]);
  });

  testWidgets('a screen reader moves the row up and down', (tester) async {
    final semantics = tester.ensureSemantics();
    final moved = <String>[];
    await pumpComponent(
      tester,
      list([
        for (final (i, name) in ['Bench Press', 'Overhead Press'].indexed)
          BuilderRow(
            index: i,
            name: name,
            values: const [],
            menu: const [],
            onMoveUp: i == 0 ? null : () => moved.add('$name up'),
            onMoveDown: i == 1 ? null : () => moved.add('$name down'),
          ),
      ]),
    );
    final widgets = WidgetsLocalizations.of(
      tester.element(find.text('Bench Press')),
    );
    final reorder = lookupAppLocalizations(const Locale('en')).programReorder;
    final handles = find.bySemanticsLabel(reorder);
    expect(handles, findsNWidgets(2));
    List<String> actions(int index) {
      final node = tester.getSemantics(handles.at(index));
      return [
        for (final id in node.getSemanticsData().customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label!,
      ];
    }

    expect(actions(0), [widgets.reorderItemDown]);
    expect(actions(1), [widgets.reorderItemUp]);
    for (final (index, label) in [
      (0, widgets.reorderItemDown),
      (1, widgets.reorderItemUp),
    ]) {
      final node = tester.getSemantics(handles.at(index));
      node.owner!.performAction(
        node.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(
          CustomSemanticsAction(label: label),
        ),
      );
    }
    expect(moved, ['Bench Press down', 'Overhead Press up']);
    semantics.dispose();
  });

  test("a circuit's header counts its rounds", () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(
      l10n.builderRowCircuit(1, '1:30'),
      'Circuit · 1 round · rest after each round 1:30',
    );
    expect(
      l10n.builderRowCircuit(3, '1:30'),
      'Circuit · 3 rounds · rest after each round 1:30',
    );
  });
}
