import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/workout/presentation/widgets/tap_pause.dart';

void main() {
  testWidgets('a hurried second tap is lost, a later one counts', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      TapPause(
        child: Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              taps++;
              TapPause.of(context).start();
            },
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final target = find.byType(GestureDetector);
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(target);
    expect(taps, 1);
    await tester.pump(TapPause.length);
    await tester.tap(target);
    expect(taps, 2);
    await tester.pump(TapPause.length);
  });

  testWidgets('scrolling goes on during it', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TapPause(
          child: ListView(
            controller: controller,
            children: const [SizedBox(height: 2000)],
          ),
        ),
      ),
    );
    tester.state<TapPauseState>(find.byType(TapPause)).start();
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    expect(controller.offset, greaterThan(100));
    await tester.pumpAndSettle(TapPause.length);
  });
}
