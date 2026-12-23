import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/set_bubble.dart';

Future<void> _pump(WidgetTester tester, Widget bubble) => tester.pumpWidget(
  MaterialApp(
    theme: AppPreset.slate.lightTheme(),
    home: Scaffold(body: Center(child: bubble)),
  ),
);

void main() {
  testWidgets('it is 48px and tells a screen reader its set', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      const SetBubble(label: '1', semanticLabel: 'Set 1, done', done: true),
    );
    expect(tester.getSize(find.byType(SetBubble)), const Size.square(48));
    expect(find.bySemanticsLabel('Set 1, done'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a group letter is small', (tester) async {
    await _pump(tester, const SetBubble.letter('A'));
    expect(find.text('A'), findsOneWidget);
    expect(
      tester.getSize(find.byType(SetBubble)),
      const Size.square(SetBubble.smallDiameter),
    );
  });
}
