import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/features/exercises/domain/custom_exercise.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';

void main() {
  String typed(String text, int max) => maxLengthFormatter(max)
      .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
      .text;

  test('a custom exercise name or note it accepts always validates', () {
    final name = typed(
      '💪' * CustomExerciseLimits.maxNameLength,
      CustomExerciseLimits.maxNameLength,
    );
    final note = typed(
      '💪' * CustomExerciseLimits.maxNoteLength,
      CustomExerciseLimits.maxNoteLength,
    );
    expect(
      validateCustomExercise(
        CustomExercise(name: name, mainMuscles: const [Muscle.pec], note: note),
      ),
      isEmpty,
    );
  });
}
