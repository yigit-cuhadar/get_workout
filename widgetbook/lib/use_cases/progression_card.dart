import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/workout/presentation/widgets/progression_card.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

Widget _padded(Widget child) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 20),
  child: child,
);

@widgetbook.UseCase(name: 'Suggest', type: ProgressionSuggestion)
Widget progressionSuggestion(BuildContext context) => _padded(
  ProgressionSuggestion(
    title: context.knobs.string(
      label: 'Target',
      initialValue: 'Today: 85 kg × 6–8',
    ),
    reason: context.knobs.string(
      label: 'Reason',
      initialValue: 'Every set reached 8 reps last time.',
    ),
    stepLabel: '+2.5 kg',
    onStep: () {},
    onUse: () {},
    onNotToday: () {},
  ),
);

@widgetbook.UseCase(name: 'Auto-filled', type: ProgressionAutofilled)
Widget progressionAutofilled(BuildContext context) => _padded(
  ProgressionAutofilled(text: 'Targets raised from last time', onUndo: () {}),
);

@widgetbook.UseCase(name: 'Free user', type: ProgressionLocked)
Widget progressionLocked(BuildContext context) =>
    _padded(ProgressionLocked(onSeePremium: () {}, onClose: () {}));
