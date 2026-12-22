import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/app/theme.dart';
import 'package:get_workout/features/workout/presentation/widgets/plates_row.dart';
import 'package:get_workout/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final chevron = find.byWidgetPredicate(
    (w) => w is ForgeIcon && w.icon == ForgeIcons.chevronRight,
  );
  Future<void> pump(WidgetTester tester, PlatesRow row) => tester.pumpWidget(
    MaterialApp(
      theme: AppPreset.slate.lightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: row)),
    ),
  );

  testWidgets('a tap opens the plates, none for a load below the bar', (
    tester,
  ) async {
    var opened = 0;
    await pump(
      tester,
      PlatesRow(
        plates: const [],
        title: '32.5 kg / side',
        summary: '25 + 5 + 2.5 · 20 kg bar',
        onTap: () => opened++,
      ),
    );
    await tester.tap(chevron);
    expect(opened, 1);
    await pump(
      tester,
      const PlatesRow(plates: [], title: 'Lighter than the bar'),
    );
    expect(chevron, findsNothing);
  });

  testWidgets('locked, it says Premium and opens the paywall', (tester) async {
    var opened = 0;
    await pump(tester, PlatesRow.locked(onTap: () => opened++));
    expect(find.text('Premium'), findsOneWidget);
    await tester.tap(find.text('Plates per side'));
    expect(opened, 1);
  });
}
