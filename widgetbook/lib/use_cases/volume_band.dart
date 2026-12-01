import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/core/widgets/volume_band.dart';
import 'package:get_workout/features/exercises/domain/muscle_volume.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The card's scale: 25 sets fill the track.
const _scale = 25.0;

@widgetbook.UseCase(name: 'Below, in and above the band', type: VolumeBand)
Widget volumeBands(BuildContext context) => Padding(
  padding: const EdgeInsets.all(Gap.md),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      VolumeBand(
        muscle: Muscle.pec,
        sets: MuscleSets(
          main: context.knobs.double.slider(
            label: 'Chest main sets',
            initialValue: 10,
            max: _scale,
            divisions: 25,
          ),
          assisting: context.knobs.double.slider(
            label: 'Chest assisting sets',
            initialValue: 8,
            max: _scale,
            divisions: 25,
          ),
        ),
        scale: _scale,
      ),
      const VolumeBand(
        muscle: Muscle.frontDelt,
        sets: MuscleSets(main: 18, assisting: 8),
        scale: _scale,
      ),
      const VolumeBand(
        muscle: Muscle.hamstring,
        sets: MuscleSets(main: 8),
        scale: _scale,
      ),
      const VolumeBand(muscle: Muscle.calf, sets: MuscleSets(), scale: _scale),
    ],
  ),
);
