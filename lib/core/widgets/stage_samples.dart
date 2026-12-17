import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/exercises/domain/exercise.dart';
import '../../features/exercises/presentation/widgets/exercise_thumbnail.dart';
import '../../features/programs/presentation/program_text.dart';
import '../../features/settings/domain/user_settings.dart';
import '../../features/settings/presentation/settings_cubit.dart';
import '../../l10n/app_localizations.dart';
import 'exercise_row.dart';
import '../../features/exercises/presentation/vocabulary_labels.dart';

/// A sample weight drawn on a stage: fixed for each unit, never converted,
/// so each reads as a round number.
typedef SampleWeight = ({double kg, double lb});

/// The figures the stages of onboarding and the paywall show. They are
/// illustrations, the same for everyone, never the user's data.
abstract final class StageSamples {
  static const SampleWeight e1rm = (kg: 72.5, lb: 160);
  static const SampleWeight e1rmGain = (kg: 7.5, lb: 15);

  /// The estimated max of the eight weeks up to [e1rm], as a share of it.
  static const e1rmTrend = [0.9, 0.91, 0.92, 0.94, 0.95, 0.97, 0.98, 1.0];
  static const SampleWeight squatGain = (kg: 10, lb: 20);
  static const SampleWeight bodyWeight = (kg: 78.4, lb: 172.8);
  static const SampleWeight bodyWeightChange = (kg: 1.6, lb: 3.5);

  /// The sets already logged before [nextSet], each [nextSetReps].
  static const SampleWeight lastSet = (kg: 60, lb: 130);
  static const loggedSets = 2;
  static const SampleWeight nextSet = (kg: 62.5, lb: 135);
  static const SampleWeight nextSetGain = (kg: 2.5, lb: 5);
  static const nextSetReps = 8;
  static const SampleWeight record = (kg: 70, lb: 155);
  static const recordReps = 5;
  static const restSeconds = 90;

  /// The sets and reps each exercise of the sample workout shows.
  static const workoutSets = 4;
  static const workoutRepMin = 6;
  static const workoutRepMax = 8;
}

/// The words of [StageSamples].
extension StageSampleText on AppLocalizations {
  double _value(SampleWeight weight, WeightUnit unit) => switch (unit) {
    WeightUnit.kg => weight.kg,
    WeightUnit.lb => weight.lb,
  };

  String _number(double value) => (NumberFormat.decimalPattern(
    localeName,
  )..maximumFractionDigits = 1).format(value);

  /// "62.5 kg".
  String sampleWeight(SampleWeight weight, WeightUnit unit) {
    final number = _number(_value(weight, unit));
    return switch (unit) {
      WeightUnit.kg => programWeightKg(number),
      WeightUnit.lb => programWeightLb(number),
    };
  }

  /// The number alone, "72.5".
  String sampleNumber(SampleWeight weight, WeightUnit unit) =>
      _number(_value(weight, unit));

  /// "↑ 2.5", the unit left to the weight beside it.
  String sampleRise(SampleWeight weight, WeightUnit unit) =>
      '↑ ${sampleNumber(weight, unit)}';

  /// "62.5 kg × 8".
  String sampleSet(SampleWeight weight, int reps, WeightUnit unit) =>
      strengthSetWeight(sampleWeight(weight, unit), reps);

  /// "4 × 6–8".
  String get sampleSetsAndReps => programSetsTimes(
    StageSamples.workoutSets,
    programRepRange(StageSamples.workoutRepMin, StageSamples.workoutRepMax),
  );
}

/// The user's weight unit, kg until the settings say otherwise.
WeightUnit watchSampleUnit(BuildContext context) =>
    context.select((SettingsCubit cubit) => cubit.state.settings.weightUnit);

/// The Strength card as Progress shows it, filled with [StageSamples]:
/// the bench press's estimated max over eight weeks, rising.
class E1rmSampleCard extends StatelessWidget {
  const E1rmSampleCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = watchSampleUnit(context);
    final top = switch (unit) {
      WeightUnit.kg => StageSamples.e1rm.kg,
      WeightUnit.lb => StageSamples.e1rm.lb,
    };
    return IgnorePointer(
      child: StatTile(
        title: l10n.stageSampleBench,
        subtitle: Text(
          l10n.stageSampleE1rm,
          style: Theme.of(context).textTheme.labelMedium!.copyWith(
            fontWeight: FontWeight.w400,
            color: ForgeStyle.of(context).colors.inkMuted,
          ),
        ),
        figure: l10n.sampleNumber(StageSamples.e1rm, unit),
        unit: l10n.weightUnitLabel(unit),
        change: l10n.summaryChangeUp(
          l10n.sampleWeight(StageSamples.e1rmGain, unit),
        ),
        changeIsGood: true,
        chart: TrendLine(
          values: [for (final share in StageSamples.e1rmTrend) top * share],
        ),
      ),
    );
  }
}

/// A small square holding [icon], in the stage's colours: the start of a
/// [StageNote].
class StageIconTile extends StatelessWidget {
  const StageIconTile(this.icon, {super.key}) : danger = false;

  /// In the danger colour: a mistake.
  const StageIconTile.danger(this.icon, {super.key}) : danger = true;

  final ForgeIconData icon;
  final bool danger;

  static const double _side = 30;
  static const double _icon = 18;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return Container(
      width: _side,
      height: _side,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: danger ? style.colors.danger : style.colors.featured,
        borderRadius: BorderRadius.circular(style.radii.sm),
      ),
      child: ForgeIcon(icon, size: _icon, color: style.colors.onFeatured),
    );
  }
}

/// A success check at the start of a [StageNote].
class StageCheck extends StatelessWidget {
  const StageCheck({super.key});

  static const double _side = 22;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    return Container(
      width: _side,
      height: _side,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.success),
      child: ForgeIcon(ForgeIcons.check, size: 14, color: colors.onAccent),
    );
  }
}

/// The note of the next set: "Bench press · next set" over "62.5 kg × 8"
/// and its rise, with [StageSamples]' figures.
class NextSetNote extends StatelessWidget {
  const NextSetNote({super.key, this.next = false});

  /// Words the set as the progression hint does: "Next: 62.5 kg × 8".
  final bool next;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = watchSampleUnit(context);
    final set = l10n.sampleSet(
      StageSamples.nextSet,
      StageSamples.nextSetReps,
      unit,
    );
    return StageNote(
      caption: l10n.stageSampleNextSet(l10n.stageSampleBench),
      text: next ? l10n.stageSampleNext(set) : set,
      trailing: Text(
        l10n.sampleRise(StageSamples.nextSetGain, unit),
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          fontWeight: FontWeight.w600,
          color: ForgeStyle.of(context).colors.success,
        ),
      ),
    );
  }
}

/// The New record note, with [StageSamples]' bench press.
class RecordNote extends StatelessWidget {
  const RecordNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = watchSampleUnit(context);
    return StageNote(
      leading: const StageIconTile(ForgeIcons.emojiEvents),
      caption: l10n.recordNew,
      text:
          '${l10n.stageSampleBench} '
          '${l10n.sampleSet(StageSamples.record, StageSamples.recordReps, unit)}',
    );
  }
}

/// The rest countdown note: "Rest 1:30".
class RestNote extends StatelessWidget {
  const RestNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StageNote(
      leading: const StageIconTile(ForgeIcons.timer),
      text: l10n.restRemaining(l10n.restClock(StageSamples.restSeconds)),
    );
  }
}

/// A week of seven tiles in the order of [weekdays] (ISO weekdays): each a
/// training day of [training] filled with its weekday's letter over its
/// label if it has one, or a rest day faded with [restLabel]. On a stage.
class StageWeek extends StatelessWidget {
  const StageWeek({
    super.key,
    required this.weekdays,
    required this.training,
    this.restLabel,
  });

  final List<int> weekdays;

  /// Each training weekday with its label, if any.
  final Map<int, String?> training;

  /// Under a rest day's letter; none without it.
  final String? restLabel;

  static const double _height = 52;
  static const double _fade = 0.12;
  static const double _fadeText = 0.5;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final letters = MaterialLocalizations.of(context).narrowWeekdays;
    final labelStyle = text.labelSmall!.copyWith(fontWeight: FontWeight.w400);
    // One full label line on every tile once any tile has a label, so every
    // tile's column is as tall and a large text scale shrinks all alike.
    double? labelLine;
    if (restLabel != null || training.values.any((label) => label != null)) {
      final line = TextPainter(
        text: TextSpan(text: ' ', style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      labelLine = line.height;
      line.dispose();
    }
    return Row(
      spacing: Gap.xs + 2,
      children: [
        for (final weekday in weekdays)
          Expanded(
            child: switch (training.containsKey(weekday)) {
              true => _tile(
                style,
                letter: letters[weekday % 7],
                label: training[weekday],
                labelLine: labelLine,
                fill: colors.surface,
                ink: colors.ink,
                muted: colors.inkMuted,
                text: text,
                labelStyle: labelStyle,
              ),
              false => _tile(
                style,
                letter: letters[weekday % 7],
                label: restLabel,
                labelLine: labelLine,
                fill: colors.onFeatured.withValues(alpha: _fade),
                ink: colors.onFeatured.withValues(alpha: _fadeText),
                muted: colors.onFeatured.withValues(alpha: _fadeText),
                text: text,
                labelStyle: labelStyle,
              ),
            },
          ),
      ],
    );
  }

  Widget _tile(
    ForgeStyle style, {
    required String letter,
    required String? label,
    required double? labelLine,
    required Color fill,
    required Color ink,
    required Color muted,
    required TextTheme text,
    required TextStyle labelStyle,
  }) => Container(
    height: _height,
    padding: const EdgeInsets.symmetric(horizontal: 2),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(style.radii.md),
    ),
    // Only a long label shrinks to the tile's width, so the letters stay one
    // size on every tile; the whole tile shrinks only under a large text
    // scale, to keep within its height.
    child: LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                letter,
                style: text.labelLarge!.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              if (labelLine != null)
                SizedBox(
                  height: labelLine,
                  child: label == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: labelStyle.copyWith(color: muted),
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// "Your first workout": [exercises]' pictures and names, each with
/// [StageSamples]' sets and reps.
class FirstWorkoutSample extends StatelessWidget {
  const FirstWorkoutSample(this.exercises, {super.key});

  final List<Exercise> exercises;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IgnorePointer(
      child: SectionCard.plain(
        title: l10n.stageSampleFirstWorkout,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final exercise in exercises)
              ExerciseRow(
                name: exercise.localized(context).name,
                detail: l10n.sampleSetsAndReps,
                thumbnail: ExerciseThumbnail(exercise),
              ),
          ],
        ),
      ),
    );
  }
}

/// The bench press's sets logged so far, each with a success check, and
/// the next set's note under them, with [StageSamples]' figures.
class LoggedSetsSample extends StatelessWidget {
  const LoggedSetsSample({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = watchSampleUnit(context);
    final text = Theme.of(context).textTheme;
    final colors = ForgeStyle.of(context).colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Gap.md,
      children: [
        SectionCard.plain(
          title: l10n.stageSampleBench,
          child: Column(
            spacing: Gap.sm,
            children: [
              for (var number = 1; number <= StageSamples.loggedSets; number++)
                Row(
                  spacing: Gap.md,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.workoutSetBubble(number),
                        style: text.bodyMedium!.copyWith(
                          color: colors.inkMuted,
                        ),
                      ),
                    ),
                    Text(
                      l10n.sampleSet(
                        StageSamples.lastSet,
                        StageSamples.nextSetReps,
                        unit,
                      ),
                      style: text.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const StageCheck(),
                  ],
                ),
            ],
          ),
        ),
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: NextSetNote(next: true),
        ),
      ],
    );
  }
}
