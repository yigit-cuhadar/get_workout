import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/presentation/profile_questions.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The studio's ProfileAnswers card: one of the app's answers on Forge's
/// question page, as [ProfileQuestion] lays it out. Named after the card
/// so the catalog files it under that name.
class ProfileAnswers extends StatelessWidget {
  const ProfileAnswers({
    super.key,
    required this.step,
    required this.title,
    required this.answer,
    this.eyebrow,
    this.info,
    this.scrolls = false,
  });

  final int step;
  final String title;
  final Widget answer;
  final String? eyebrow;
  final String? info;
  final bool scrolls;

  static const _count = 9;

  @override
  Widget build(BuildContext context) => OnboardingQuestion(
    step: step,
    count: _count,
    onBack: () {},
    backLabel: 'Back',
    counterLabel: '${step + 1} / $_count',
    body: OnboardingQuestionBody(
      eyebrow: eyebrow,
      title: title,
      info: info,
      scrolls: scrolls,
      answer: answer,
    ),
    actionLabel: 'Continue',
    onAction: () {},
  );
}

@widgetbook.UseCase(name: 'Number question', type: ProfileAnswers)
Widget numberProfileAnswer(BuildContext context) => const _Height();

@widgetbook.UseCase(name: 'Birth year', type: ProfileAnswers)
Widget birthYearProfileAnswer(BuildContext context) => const _BirthYear();

@widgetbook.UseCase(name: 'Equipment question', type: ProfileAnswers)
Widget equipmentProfileAnswer(BuildContext context) => const _Equipment();

class _Height extends StatefulWidget {
  const _Height();

  @override
  State<_Height> createState() => _HeightState();
}

class _HeightState extends State<_Height> {
  bool _cm = true;

  /// In centimetres or in inches, as the unit switch shows it.
  double _value = 180;

  @override
  Widget build(BuildContext context) => ProfileAnswers(
    step: 6,
    title: 'How tall are you?',
    answer: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.md,
      children: [
        Center(
          child: SizedBox(
            width: 180,
            child: ForgeSegmentedControl<bool>(
              segments: const [
                ForgeSegment(value: true, label: 'cm'),
                ForgeSegment(value: false, label: 'ft in'),
              ],
              selected: _cm,
              onChanged: (cm) => setState(() {
                _value = (cm ? _value * 2.54 : _value / 2.54).roundToDouble();
                _cm = cm;
              }),
            ),
          ),
        ),
        NumberPicker.ruler(
          key: ValueKey(_cm),
          label: 'Height',
          unit: _cm ? 'cm' : null,
          parts: _cm
              ? null
              : (value) {
                  final (:feet, :inches) = feetAndInches(value);
                  return [('$feet', 'ft'), (formatProfileNumber(inches), 'in')];
                },
          min: _cm ? 100 : 40,
          max: _cm ? 250 : 98,
          step: 1,
          value: _value,
          onChanged: (value) => setState(() => _value = value),
          onValueTap: () {},
        ),
      ],
    ),
  );
}

class _BirthYear extends StatefulWidget {
  const _BirthYear();

  @override
  State<_BirthYear> createState() => _BirthYearState();
}

class _BirthYearState extends State<_BirthYear> {
  double _year = 1995;

  @override
  Widget build(BuildContext context) => ProfileAnswers(
    step: 7,
    title: 'What year were you born?',
    answer: NumberPicker.wheel(
      label: 'Birth year',
      min: 1926,
      max: 2013,
      step: 1,
      value: _year,
      grouped: false,
      onChanged: (year) => setState(() => _year = year),
    ),
  );
}

class _Equipment extends StatefulWidget {
  const _Equipment();

  @override
  State<_Equipment> createState() => _EquipmentState();
}

class _EquipmentState extends State<_Equipment> {
  Set<Equipment> _owned = {...EquipmentProfile.fullGym.equipment};

  @override
  Widget build(BuildContext context) => ProfileAnswers(
    step: 4,
    eyebrow: 'Generate a program',
    title: 'What equipment do you have?',
    info: 'Pick the closest set. Bodyweight exercises are always included.',
    scrolls: true,
    answer: EquipmentAnswer(
      owned: _owned,
      onPreset: (preset) => setState(() => _owned = {...preset.equipment}),
      onEquipment: (owned) => setState(() => _owned = owned),
    ),
  );
}
