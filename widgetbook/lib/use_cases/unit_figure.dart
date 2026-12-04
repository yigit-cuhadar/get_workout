import 'package:forge_ui/forge_ui.dart';
import 'package:get_workout/core/widgets/unit_figure.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'Figure and unit', type: UnitFigure)
Widget unitFigure(BuildContext context) => Padding(
  padding: const EdgeInsets.all(Gap.md),
  child: UnitFigure(
    context.knobs.string(label: 'Value', initialValue: '82.4'),
    unit: context.knobs.string(label: 'Unit', initialValue: 'kg'),
  ),
);
