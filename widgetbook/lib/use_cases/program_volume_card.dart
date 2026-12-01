import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/core/widgets/program_volume_card.dart';
import 'package:get_workout/features/exercises/domain/muscle_volume.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: "A program's weekly sets", type: ProgramVolumeCard)
Widget programVolumeCard(BuildContext context) {
  final shoulders = context.knobs.double.slider(
    label: 'Shoulder assisting sets',
    initialValue: 16,
    max: 30,
    divisions: 60,
  );
  return Padding(
    padding: const EdgeInsets.all(Gap.md),
    child: ProgramVolumeCard(
      sets: {
        Muscle.frontDelt: MuscleSets(main: 6, assisting: shoulders),
        Muscle.pec: const MuscleSets(main: 12, assisting: 4),
        Muscle.lat: const MuscleSets(main: 12),
        Muscle.triceps: const MuscleSets(main: 3, assisting: 14),
        Muscle.biceps: const MuscleSets(main: 4, assisting: 4),
      },
      total: 96,
      basis: context.knobs.string(
        label: 'Basis',
        initialValue: 'By your training days · Upper ×2, Lower ×2',
      ),
      onTap: () {},
    ),
  );
}
