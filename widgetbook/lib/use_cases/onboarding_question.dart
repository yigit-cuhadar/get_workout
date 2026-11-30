import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/core/widgets/muscle_model.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/presentation/profile_questions.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

// The question's own forms are in the Forge widgetbook; these are the app's
// answers in it.

@widgetbook.UseCase(name: 'Answer filling the page', type: OnboardingQuestion)
Widget filledOnboardingQuestion(BuildContext context) => OnboardingQuestion(
  step: 2,
  count: 6,
  onBack: () {},
  backLabel: 'Back',
  counterLabel: '3 / 6',
  body: const OnboardingQuestionBody.filled(
    eyebrow: 'Generate a program',
    title: 'Any areas to focus on?',
    info: 'They get more sets. Tap up to 2, or none.',
    answer: MuscleModel.loading(),
  ),
  actionLabel: 'Continue',
  onAction: () {},
);

@widgetbook.UseCase(name: 'Equipment question', type: OnboardingQuestion)
Widget equipmentOnboardingQuestion(BuildContext context) => const _Equipment();

class _Equipment extends StatefulWidget {
  const _Equipment();

  @override
  State<_Equipment> createState() => _EquipmentState();
}

class _EquipmentState extends State<_Equipment> {
  Set<Equipment> _owned = {...EquipmentProfile.fullGym.equipment};

  @override
  Widget build(BuildContext context) => OnboardingQuestion(
    step: 4,
    count: 9,
    onBack: () {},
    backLabel: 'Back',
    counterLabel: '5 / 9',
    body: OnboardingQuestionBody(
      eyebrow: 'Generate a program',
      title: 'What equipment do you have?',
      info: 'Pick the closest set. Bodyweight exercises are always included.',
      answer: EquipmentAnswer(
        owned: _owned,
        onPreset: (preset) => setState(() => _owned = {...preset.equipment}),
        onEquipment: (owned) => setState(() => _owned = owned),
      ),
    ),
    actionLabel: 'Continue',
    onAction: () {},
  );
}
