import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart' show SemanticsFlag;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_bubble.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_row.dart';
import 'package:get_workout/features/workout/presentation/widgets/value_box.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _labels = SetRowLabels(
  log: 'Log',
  notDone: 'Not done',
  options: 'Set options',
  start: 'Start',
  addDrop: 'Add drop',
  removeDrop: 'Remove drop',
);

/// An iPhone 17's card.
const _cardWidth = 358.0;

Future<void> _pump(
  WidgetTester tester,
  Widget rows, {
  double width = _cardWidth,
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
  Locale? locale,
}) => tester.pumpWidget(
  MaterialApp(
    locale: locale,
    theme: AppPreset.slate.lightTheme(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    // The app's, which closes the keyboard on a tap outside a field.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: Directionality(
        textDirection: direction,
        child: KeyboardDismissal(child: child!),
      ),
    ),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: width, child: rows),
      ),
    ),
  ),
);

/// What the rows called, in order.
final _calls = <String>[];

SetRowValue _value(
  double? value, {
  double? hint,
  String unit = 'kg',
  bool missing = false,
  bool signed = false,
  FocusNode? focusNode,
  String? name,
}) => SetRowValue(
  value: value,
  hint: hint,
  unit: unit,
  decimal: unit == 'kg',
  missing: missing,
  signed: signed,
  focusNode: focusNode,
  onChanged: (typed) => _calls.add('$unit $typed'),
  onOpen: () => _calls.add('type ${name ?? unit}'),
);

SetRow _row({
  bool open = false,
  bool done = false,
  List<SetRowValue>? values,
  VoidCallback? onStart,
  String? running,
  List<SetRowDrop> drops = const [],
  VoidCallback? onAddDrop,
  String? note,
  String? hint,
  String? error,
}) => SetRow(
  label: '3',
  semanticLabel: 'Set 3',
  last: '85 × 7',
  lastStacked: 'Last 85 × 7',
  values:
      values ?? [_value(null, hint: 85), _value(null, hint: 7, unit: 'reps')],
  labels: _labels,
  open: open,
  done: done,
  onOptions: () => _calls.add('options'),
  onSelect: () => _calls.add('select'),
  onToggle: () => _calls.add('toggle'),
  onStart: onStart,
  running: running,
  drops: drops,
  onAddDrop: onAddDrop,
  note: note,
  hint: hint,
  error: error,
);

final _check = find.byWidgetPredicate(
  (w) => w is ForgeIcon && w.icon == ForgeIcons.check,
);

/// Two sets of an exercise as the page holds them: the picked one or else
/// the next one to do is open, and logging keeps the values.
class _Exercise extends StatefulWidget {
  const _Exercise();

  @override
  State<_Exercise> createState() => _ExerciseState();
}

class _ExerciseState extends State<_Exercise> {
  final _weights = [85.0, 80.0];
  final _done = [true, false];
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final next = _done.indexOf(false);
    return Column(
      children: [
        for (var i = 0; i < 2; i++)
          SetRow(
            label: '${i + 1}',
            semanticLabel: 'Set ${i + 1}',
            last: '',
            lastStacked: '',
            values: [
              SetRowValue(
                value: _weights[i],
                unit: 'kg',
                onChanged: (w) => setState(() => _weights[i] = w ?? 0),
              ),
            ],
            labels: _labels,
            done: _done[i],
            open: i == (_picked ?? next),
            onOptions: () {},
            onSelect: () => setState(() => _picked = i),
            onToggle: () => setState(() {
              _done[i] = !_done[i];
              _picked = null;
            }),
          ),
      ],
    );
  }
}

void main() {
  setUp(_calls.clear);

  testWidgets('the check takes touches from the values to the card\'s edge', (
    tester,
  ) async {
    await _pump(tester, _row(open: true));
    final row = tester.getRect(find.byType(SetRow));
    expect(row.height, 60);
    for (final at in [
      row.topRight + const Offset(-1, 1),
      row.bottomRight + const Offset(-1, -1),
      row.topRight + const Offset(-87, 30),
    ]) {
      await tester.tapAt(at);
    }
    expect(_calls, ['toggle', 'toggle', 'toggle']);
  });

  testWidgets('the bubble and last time open the options, on any row', (
    tester,
  ) async {
    for (final open in [true, false]) {
      await _pump(tester, _row(open: open));
      final row = tester.getRect(find.byType(SetRow));
      await tester.tapAt(row.topLeft + const Offset(1, 1));
      await tester.tap(find.text('85 × 7'));
    }
    expect(_calls, ['options', 'options', 'options', 'options']);
  });

  testWidgets('a row further down is picked, never logged', (tester) async {
    await _pump(tester, _row());
    final row = tester.getRect(find.byType(SetRow));
    expect(_check, findsNothing);
    await tester.tapAt(row.centerRight - const Offset(40, 0));
    expect(_calls, ['select']);
    await tester.tap(find.text('85'));
    await tester.tap(find.text('7'));
    expect(_calls.skip(1), ['type kg', 'type reps']);
  });

  testWidgets('a set logged by mistake is taken back in two taps, its values '
      'kept', (tester) async {
    await _pump(tester, const _Exercise());
    // The second set is next: its check, after the first one's tick.
    await tester.tap(_check.first);
    await tester.pump();
    expect(find.text('Not\ndone'), findsOneWidget);
    expect(_check, findsNothing);
    await tester.tap(find.text('Not\ndone'));
    await tester.pump();
    expect(find.text('Not\ndone'), findsNothing);
    expect(find.text('85'), findsOneWidget);
    expect(
      tester
          .widgetList<SetRow>(find.byType(SetRow))
          .map((row) => (row.done, row.open)),
      [(false, true), (false, false)],
    );
  });

  testWidgets('typing replaces the value and Log keeps the keyboard until it '
      'is let go', (tester) async {
    await _pump(
      tester,
      _row(
        open: true,
        values: [
          _value(82.5),
          _value(7, unit: 'reps'),
        ],
      ),
    );
    await tester.tap(find.text('82.5'));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText).first);
    expect(field.focusNode.hasFocus, isTrue);
    expect(field.controller.selection.textInside('82.5'), '82.5');
    await tester.enterText(find.byType(EditableText).first, '87,5');
    await tester.enterText(find.byType(EditableText).first, '');
    expect(_calls, ['kg 87.5', 'kg null']);

    final row = tester.getRect(find.byType(SetRow));
    await tester.tapAt(row.centerRight - const Offset(4, 0));
    await tester.pump();
    expect(_calls.last, 'toggle');
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('a tap on the other value moves the typing there', (
    tester,
  ) async {
    await _pump(tester, _row(open: true));
    await tester.tap(find.text('85'));
    await tester.pump();
    await tester.tap(find.text('7'));
    await tester.pump();
    final fields = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(fields.map((f) => f.focusNode.hasFocus), [false, true]);
  });

  testWidgets('a value of another row is tapped without the keyboard '
      'closing', (tester) async {
    await _pump(
      tester,
      Column(
        children: [
          _row(open: true),
          _row(values: [_value(90, name: 'other')]),
        ],
      ),
    );
    await tester.tap(find.text('85'));
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText).first);
    final finger = await tester.startGesture(tester.getCenter(find.text('90')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(field.focusNode.hasFocus, isTrue);
    await finger.up();
    expect(_calls, ['type other']);
  });

  testWidgets('a value stepped from outside shows in the box being typed '
      'in', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Future<void> pump(double? value) => _pump(
      tester,
      _row(open: true, values: [_value(value, hint: 80, focusNode: focus)]),
    );
    await pump(null);
    focus.requestFocus();
    await tester.pump();
    String typed() =>
        tester.widget<EditableText>(find.byType(EditableText)).controller.text;
    // The suggestion stays to be seen while nothing is typed.
    expect(typed(), isEmpty);
    expect(find.text('80'), findsOneWidget);
    await pump(82.5);
    expect(typed(), '82.5');

    // Pounds come back from kilos a hair off; what is typed stays.
    await tester.enterText(find.byType(EditableText), '135.');
    await pump(134.99);
    expect(typed(), '135.');
  });

  testWidgets('a weight never entered is outlined and says so', (tester) async {
    await _pump(
      tester,
      _row(
        open: true,
        values: [_value(null, missing: true), _value(null, hint: 8)],
        hint: 'First time: tap kg',
      ),
    );
    expect(find.text('kg'), findsOneWidget);
    expect(find.text('First time: tap kg'), findsOneWidget);

    await _pump(
      tester,
      _row(open: true, hint: 'First time: tap kg', error: 'Enter it first'),
    );
    expect(find.text('Enter it first'), findsOneWidget);
    expect(find.text('First time: tap kg'), findsNothing);
  });

  testWidgets('a timed set starts, and while it counts there is nothing to '
      'press by mistake', (tester) async {
    void start() => _calls.add('start');
    final seconds = [_value(null, hint: 45, unit: 's')];
    await _pump(tester, _row(open: true, values: seconds, onStart: start));
    await tester.tap(find.text('Start'));
    expect(_calls, ['start']);

    await _pump(
      tester,
      _row(open: true, values: seconds, onStart: start, running: '0:27'),
    );
    expect(find.text('0:27'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    final row = tester.getRect(find.byType(SetRow));
    await tester.tapAt(row.centerRight - const Offset(40, 0));
    expect(_calls, ['start']);
  });

  testWidgets('with a weight, Start has a line of its own', (tester) async {
    await _pump(
      tester,
      _row(
        open: true,
        values: [
          _value(null, hint: 24),
          _value(null, hint: 40, unit: 's'),
        ],
        onStart: () => _calls.add('start'),
      ),
    );
    expect(
      tester.getCenter(find.text('Start')).dy,
      greaterThan(tester.getCenter(find.text('24')).dy + 40),
    );
    await tester.tap(find.text('Start'));
    expect(_calls, ['start']);
  });

  testWidgets('a drop is removed by its ✕ alone, one check logs them all', (
    tester,
  ) async {
    await _pump(
      tester,
      _row(
        open: true,
        onAddDrop: () => _calls.add('add'),
        drops: [
          for (final i in [1, 2])
            SetRowDrop(
              label: 'Drop $i',
              values: [
                _value(20),
                _value(8, unit: 'reps'),
              ],
              onRemove: () => _calls.add('remove $i'),
            ),
        ],
      ),
    );
    await tester.tap(find.text('Drop 2'), warnIfMissed: false);
    expect(_calls, isEmpty);
    final drop = tester.getCenter(find.text('Drop 2'));
    await tester.tapAt(
      Offset(tester.getTopLeft(find.byType(SetRow)).dx + 4, drop.dy),
    );
    await tester.tap(find.text('Add drop'));
    await tester.tap(_check);
    expect(_calls, ['remove 2', 'add', 'toggle']);
  });

  testWidgets('large text puts last time under the values', (tester) async {
    await _pump(
      tester,
      Column(
        children: [
          const SetRowHeader(last: 'Last time', values: ['kg', 'Reps']),
          _row(open: true),
          _row(done: true),
        ],
      ),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Last time'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Last 85 × 7').first).dy,
      greaterThan(tester.getBottomLeft(find.text('85').first).dy),
    );
    final row = tester.getRect(find.byType(SetRow).first);
    await tester.tapAt(row.bottomRight - const Offset(1, 1));
    await tester.tap(find.text('Last 85 × 7').first);
    expect(_calls, ['toggle', 'options']);
    // Under a closed row's values it picks the set like the rest of them.
    await tester.tap(find.text('Last 85 × 7').last);
    expect(_calls.last, 'select');
  });

  testWidgets('the narrowest phone and the largest text fit', (tester) async {
    for (final (width, scale) in [(288.0, 1.0), (288.0, 3.1), (358.0, 3.1)]) {
      await _pump(
        tester,
        SingleChildScrollView(
          child: Column(
            children: [
              _row(
                open: true,
                values: [
                  _value(1002.5),
                  _value(100, unit: 'reps'),
                ],
                note: 'Note: belt on',
                onStart: () {},
                onAddDrop: () {},
              ),
              _row(done: true),
              SetRowAdd(label: 'Add set', onPressed: () {}, divided: true),
            ],
          ),
        ),
        width: width,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a weight stays readable on the narrowest phone with the '
      'largest text', (tester) async {
    await _pump(
      tester,
      _row(
        open: true,
        values: [
          _value(107.5),
          _value(8, unit: 'reps'),
        ],
      ),
      width: 288,
      textScale: 3.1,
    );
    expect(tester.getRect(find.text('107.5')).width, greaterThan(50));
  });

  testWidgets('in Arabic an added weight keeps its last digit', (tester) async {
    for (final open in [true, false]) {
      await _pump(
        tester,
        _row(
          open: open,
          values: [
            _value(5, signed: true),
            _value(8, unit: 'reps'),
          ],
        ),
        direction: TextDirection.rtl,
        locale: const Locale('ar'),
      );
      await tester.pump();
      const text = '\u2066+5\u2069';
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      expect(
        paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: text.indexOf('5'),
            extentOffset: text.indexOf('5') + 1,
          ),
        ),
        isNotEmpty,
      );
    }
  });

  testWidgets('right to left, the check is at the left edge', (tester) async {
    await _pump(tester, _row(open: true), direction: TextDirection.rtl);
    final row = tester.getRect(find.byType(SetRow));
    await tester.tapAt(row.topLeft + const Offset(1, 1));
    await tester.tapAt(row.topRight + const Offset(-1, 1));
    expect(_calls, ['toggle', 'options']);
    expect(
      tester.getCenter(find.text('85')).dx,
      greaterThan(tester.getCenter(find.text('7')).dx),
    );
  });

  testWidgets('screen readers hear what each part of the row does', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _row(open: true));
    expect(find.bySemanticsLabel('Set options, Set 3, Last 85 × 7'), findsOne);
    expect(find.bySemanticsLabel('Log, Set 3'), findsOne);
    expect(
      tester.getSemantics(find.bySemanticsLabel('reps')),
      isSemantics(isTextField: true, value: '7, suggested', hasTapAction: true),
    );
    // Still one field while it is typed in.
    await tester.tap(find.text('7'));
    await tester.pump();
    expect(
      find.semantics
          .byFlag(SemanticsFlag.isTextField)
          .evaluate()
          .where((node) => !node.isMergedIntoParent),
      hasLength(2),
    );
    await _pump(tester, _row(open: true, done: true));
    expect(find.bySemanticsLabel('Not done, Set 3'), findsOne);
    semantics.dispose();
  });

  testWidgets('the open row\'s bubble is the current one', (tester) async {
    await _pump(tester, _row(open: true));
    expect(tester.widget<SetBubble>(find.byType(SetBubble)).selected, isTrue);
  });

  testWidgets('Add set', (tester) async {
    await _pump(
      tester,
      SetRowAdd(label: 'Add set', onPressed: () => _calls.add('add')),
    );
    await tester.tapAt(
      tester.getRect(find.byType(SetRowAdd)).centerRight - const Offset(2, 0),
    );
    expect(_calls, ['add']);
  });
}
