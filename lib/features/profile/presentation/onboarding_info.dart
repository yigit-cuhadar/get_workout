import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/stage_samples.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_queries.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/exercise_motion_cubit.dart';
import '../../exercises/presentation/widgets/exercise_stage_motion.dart';
import '../../exercises/presentation/widgets/exercise_thumbnail.dart';
import '../../programs/domain/calendar_date.dart';
import '../../programs/domain/program_schedule.dart';
import '../../settings/presentation/first_weekday.dart';
import '../domain/obstacle.dart';
import '../domain/user_profile.dart';
import 'profile_form_cubit.dart';
import 'profile_questions.dart';
import '../../exercises/presentation/vocabulary_labels.dart';

/// Display names of the obstacles.
extension ObstacleLabels on AppLocalizations {
  String obstacleName(Obstacle obstacle) => switch (obstacle) {
    Obstacle.dontKnowWhat => obstacleDontKnow,
    Obstacle.form => obstacleForm,
    Obstacle.motivation => obstacleMotivation,
    Obstacle.progress => obstacleProgress,
    Obstacle.time => obstacleTime,
  };

  String obstacleHint(Obstacle obstacle) => switch (obstacle) {
    Obstacle.dontKnowWhat => obstacleDontKnowInfo,
    Obstacle.form => obstacleFormInfo,
    Obstacle.motivation => obstacleMotivationInfo,
    Obstacle.progress => obstacleProgressInfo,
    Obstacle.time => obstacleTimeInfo,
  };
}

/// The icon of each obstacle's choice.
ForgeIconData obstacleIcon(Obstacle obstacle) => switch (obstacle) {
  Obstacle.dontKnowWhat => ForgeIcons.help,
  Obstacle.form => ForgeIcons.person,
  Obstacle.motivation => ForgeIcons.emojiEvents,
  Obstacle.progress => ForgeIcons.showChart,
  Obstacle.time => ForgeIcons.timer,
};

/// Onboarding's obstacle question, answered into the [ProfileFormCubit]
/// above it: one choice, each with a line on what it means.
class ObstacleQuestionBody extends StatelessWidget {
  const ObstacleQuestionBody({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ProfileFormCubit>();
    return OnboardingQuestionBody(
      title: l10n.obstacleQuestion,
      answer: BlocBuilder<ProfileFormCubit, ProfileFormState>(
        buildWhen: (previous, current) => previous.obstacle != current.obstacle,
        builder: (context, state) => OnboardingChoices(
          values: Obstacle.values,
          selected: state.obstacle,
          title: l10n.obstacleName,
          subtitle: l10n.obstacleHint,
          icon: obstacleIcon,
          onChanged: cubit.setObstacle,
        ),
      ),
    );
  }
}

/// The catalogue's exercises [owned] equipment can do, by popularity; null
/// while the catalogue loads.
List<Exercise>? watchDoable(BuildContext context, Set<Equipment> owned) {
  final catalogue = context.select(
    (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
      CatalogueReady(:final exercises) => exercises,
      _ => null,
    },
  );
  // Catalogue exercises come by popularity.
  return catalogue == null ? null : doableExercises(catalogue, owned);
}

/// The most popular compound exercise of [doable], else its most popular.
Exercise? leadExercise(List<Exercise>? doable) =>
    doable?.where((e) => e.mechanic == Mechanic.compound).firstOrNull ??
    doable?.firstOrNull;

/// The page about the answer to [question] that onboarding shows before the
/// next question ([ProfileFormState.hasInfo]): a real part of the app on
/// the stage, the answer, and how the app goes about it in three steps.
/// [page] lays the slide out; nothing shows while the answer is missing.
class OnboardingInfo extends StatelessWidget {
  const OnboardingInfo(this.question, {super.key, required this.page});

  final FormQuestion question;
  final Widget Function(IntroSlide slide) page;

  /// Exercise pictures in the equipment's grid.
  static const _pictures = 6;
  static const _pictureColumns = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.read<ProfileFormCubit>().state;
    final answers = state.answers;
    final doable = watchDoable(context, answers.equipment ?? const {});
    final firstWeekday = context.watchFirstWeekday();
    final slide = switch (question) {
      ObstacleQuestion() => switch (state.obstacle) {
        final obstacle? => _obstacle(l10n, obstacle, doable, answers),
        null => null,
      },
      FieldQuestion(:final field) => switch (field) {
        ProfileField.level => switch (answers.level) {
          final level? => _level(l10n, level),
          null => null,
        },
        ProfileField.daysPerWeek => switch (answers.daysPerWeek) {
          final days? => IntroSlide(
            visual: Center(
              child: StageWeek(
                weekdays: weekdaysFrom(firstWeekday),
                // The sheet's default: the program's days in turn.
                training: {
                  for (final (index, weekday)
                      in ProgramSchedule.suggestedWeekdays(days).indexed)
                    weekday: l10n.programDayDefault(index + 1),
                },
                restLabel: l10n.planWeekRest,
              ),
            ),
            answer: l10n.onboardingYouSaid(l10n.profileDays(days)),
            title: _daysTitle(l10n, days),
            steps: [
              (
                title: l10n.infoDaysStep1(days),
                detail: days == 2
                    ? l10n.infoDaysStep1DetailTwo
                    : l10n.infoDaysStep1Detail,
              ),
              (title: l10n.infoDaysStep2, detail: l10n.infoDaysStep2Detail),
              (title: l10n.infoDaysStep3, detail: l10n.infoDaysStep3Detail),
            ],
          ),
          null => null,
        },
        ProfileField.equipment => IntroSlide(
          answer: switch (answers.equipment) {
            final owned? => l10n.onboardingYouSaid(
              l10n.ownedEquipmentName(owned),
            ),
            null => null,
          },
          visual: _EquipmentVisual(
            pictures: doable?.take(_pictures).toList() ?? const [],
            columns: _pictureColumns,
            count: doable == null
                ? null
                : l10n.equipmentInfoCount(doable.length),
          ),
          title: doable == null
              ? l10n.equipmentInfoTitle
              : l10n.equipmentInfoCount(doable.length),
          steps: [
            (
              title: l10n.infoEquipmentStep1,
              detail: l10n.infoEquipmentStep1Detail,
            ),
            (
              title: l10n.infoEquipmentStep2,
              detail: l10n.infoEquipmentStep2Detail,
            ),
            (
              title: l10n.infoEquipmentStep3,
              detail: l10n.infoEquipmentStep3Detail,
            ),
          ],
        ),
        ProfileField.goal ||
        ProfileField.sex ||
        ProfileField.birthYear ||
        ProfileField.height ||
        ProfileField.weight ||
        ProfileField.targetWeight => null,
      },
    };
    return slide == null ? const SizedBox.shrink() : page(slide);
  }

  static IntroSlide _level(AppLocalizations l10n, Level level) => IntroSlide(
    visual: const LoggedSetsSample(),
    answer: l10n.onboardingYouSaid(l10n.levelName(level)),
    title: switch (level) {
      Level.beginner => l10n.infoBeginnerTitle,
      Level.intermediate => l10n.infoIntermediateTitle,
      Level.advanced => l10n.infoAdvancedTitle,
    },
    steps: switch (level) {
      Level.beginner => [
        (title: l10n.infoBeginnerStep1, detail: l10n.infoBeginnerStep1Detail),
        (title: l10n.infoBeginnerStep2, detail: l10n.infoBeginnerStep2Detail),
        (title: l10n.infoBeginnerStep3, detail: l10n.infoBeginnerStep3Detail),
      ],
      Level.intermediate => [
        (
          title: l10n.infoIntermediateStep1,
          detail: l10n.infoIntermediateStep1Detail,
        ),
        (
          title: l10n.infoIntermediateStep2,
          detail: l10n.infoIntermediateStep2Detail,
        ),
        (
          title: l10n.infoIntermediateStep3,
          detail: l10n.infoIntermediateStep3Detail,
        ),
      ],
      Level.advanced => [
        (title: l10n.infoAdvancedStep1, detail: l10n.infoAdvancedStep1Detail),
        (title: l10n.infoAdvancedStep2, detail: l10n.infoAdvancedStep2Detail),
        (title: l10n.infoAdvancedStep3, detail: l10n.infoAdvancedStep3Detail),
      ],
    },
  );

  static IntroSlide _obstacle(
    AppLocalizations l10n,
    Obstacle obstacle,
    List<Exercise>? doable,
    UserProfile answers,
  ) => IntroSlide(
    visual: obstacleVisual(obstacle.answer, doable, answers.daysPerWeek),
    answer: l10n.onboardingYouSaid(l10n.obstacleName(obstacle)),
    title: switch (obstacle) {
      Obstacle.dontKnowWhat => l10n.infoDontKnowTitle,
      Obstacle.form => l10n.infoFormTitle,
      Obstacle.motivation => l10n.infoMotivationTitle,
      Obstacle.progress => l10n.infoProgressTitle,
      Obstacle.time => l10n.infoTimeTitle,
    },
    steps: switch (obstacle) {
      Obstacle.dontKnowWhat => [
        (title: l10n.infoDontKnowStep1, detail: l10n.infoDontKnowStep1Detail),
        (title: l10n.infoDontKnowStep2, detail: l10n.infoDontKnowStep2Detail),
        (title: l10n.infoDontKnowStep3, detail: l10n.infoDontKnowStep3Detail),
      ],
      Obstacle.form => [
        (title: l10n.infoFormStep1, detail: l10n.infoFormStep1Detail),
        (title: l10n.infoFormStep2, detail: l10n.infoFormStep2Detail),
        (title: l10n.infoFormStep3, detail: l10n.infoFormStep3Detail),
      ],
      Obstacle.motivation => [
        (
          title: l10n.infoMotivationStep1,
          detail: l10n.infoMotivationStep1Detail,
        ),
        (
          title: l10n.infoMotivationStep2,
          detail: l10n.infoMotivationStep2Detail,
        ),
        (
          title: l10n.infoMotivationStep3,
          detail: l10n.infoMotivationStep3Detail,
        ),
      ],
      Obstacle.progress => [
        (title: l10n.infoProgressStep1, detail: l10n.infoProgressStep1Detail),
        (title: l10n.infoProgressStep2, detail: l10n.infoProgressStep2Detail),
        (title: l10n.infoProgressStep3, detail: l10n.infoProgressStep3Detail),
      ],
      Obstacle.time => [
        (title: l10n.infoTimeStep1, detail: l10n.infoTimeStep1Detail),
        (title: l10n.infoTimeStep2, detail: l10n.infoTimeStep2Detail),
        (title: l10n.infoTimeStep3, detail: l10n.infoTimeStep3Detail),
      ],
    },
  );

  static String _daysTitle(AppLocalizations l10n, int days) => switch (days) {
    2 => l10n.daysInfoTitle2,
    3 => l10n.daysInfoTitle3,
    4 => l10n.daysInfoTitle4,
    5 => l10n.daysInfoTitle5,
    _ => l10n.daysInfoTitle6,
  };
}

/// What the stage shows for [feature], an obstacle's answer, on its info
/// page and its tour page: [doable] the exercises the user can do (null
/// while they load) and [daysPerWeek] their training days.
Widget obstacleVisual(
  TourFeature feature,
  List<Exercise>? doable,
  int? daysPerWeek,
) => switch (feature) {
  TourFeature.plan => switch (doable) {
    final doable? when doable.isNotEmpty => Center(
      child: SingleChildScrollView(
        child: FirstWorkoutSample(doable.take(_firstShown).toList()),
      ),
    ),
    _ => const SizedBox.shrink(),
  },
  TourFeature.form => switch (leadExercise(doable)) {
    final exercise? => _FormVisual(exercise),
    null => const SizedBox.shrink(),
  },
  TourFeature.motivation => _MotivationVisual(daysPerWeek),
  TourFeature.progress => const _ProgressVisual(),
  TourFeature.tools => _ToolsVisual(doable),
};

/// Exercises the first workout's sample lists.
const _firstShown = 3;

/// Fewer beside the tools' two notes, so the card fits the stage.
const _toolsShown = 2;

/// The strength card, and two notes under it: a lift's gain and the body
/// weight's average.
class _ProgressVisual extends StatelessWidget {
  const _ProgressVisual();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = watchSampleUnit(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Gap.md,
      children: [
        const E1rmSampleCard(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StageNote(
            leading: const StageIconTile(ForgeIcons.trendingUp),
            text: l10n.stageSampleSquat(
              l10n.summaryChangeUp(
                l10n.sampleWeight(StageSamples.squatGain, unit),
              ),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: StageNote(
            caption: l10n.stageSampleBodyWeight,
            text:
                '${l10n.sampleWeight(StageSamples.bodyWeight, unit)}  '
                '${l10n.bodyDecrease(l10n.sampleNumber(StageSamples.bodyWeightChange, unit))}',
          ),
        ),
      ],
    );
  }
}

/// [exercise] moving: its correct form and its first mistake take turns,
/// and a Correct / Mistake control picks one to stay. Without a mistake
/// clip, the correct form plays over the first mistake's text.
class _FormVisual extends StatelessWidget {
  const _FormVisual(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) => ExerciseStageMotion(
    exercise,
    overlay: (motion) => motion.clips.length > 1
        ? _FormTurns(exercise, motion)
        : switch (exercise.localized(context).mistakes.firstOrNull) {
            final mistake? => Align(
              alignment: AlignmentDirectional.bottomStart,
              child: _MistakeNote(mistake),
            ),
            null => const SizedBox.shrink(),
          },
  );
}

/// Switches [motion] between the correct form and its first mistake after
/// each loop, until the control picks one.
class _FormTurns extends StatefulWidget {
  const _FormTurns(this.exercise, this.motion);

  final Exercise exercise;
  final MotionReady motion;

  @override
  State<_FormTurns> createState() => _FormTurnsState();
}

class _FormTurnsState extends State<_FormTurns> {
  static const _correct = 0;
  static const _mistake = 1;

  Timer? _turn;
  bool _picked = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(_FormTurns old) {
    super.didUpdateWidget(old);
    if (old.motion.selected != widget.motion.selected) _schedule();
  }

  /// After one pass of the clip playing.
  void _schedule() {
    _turn?.cancel();
    if (_picked) return;
    _turn = Timer(widget.motion.motion.duration, () {
      context.read<ExerciseMotionCubit>().select(
        widget.motion.selected == _correct ? _mistake : _correct,
      );
    });
  }

  void _pick(int clip) {
    _picked = true;
    _turn?.cancel();
    context.read<ExerciseMotionCubit>().select(clip);
  }

  @override
  void dispose() {
    _turn?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final clip = widget.motion.clips[widget.motion.selected];
    final line = clip.line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ForgeSegmentedControl<int>(
          segments: [
            ForgeSegment(value: _correct, label: l10n.motionCorrect),
            ForgeSegment(value: _mistake, label: l10n.stageCommonMistake),
          ],
          selected: line == null ? _correct : _mistake,
          onChanged: _pick,
        ),
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.bottomStart,
          child: line == null
              ? StageNote(
                  leading: const StageCheck(),
                  text: l10n.motionCorrectForm,
                )
              : _MistakeNote(
                  widget.exercise
                          .localized(context)
                          .mistakes
                          .elementAtOrNull(line) ??
                      l10n.motionMistake(line + 1),
                ),
        ),
      ],
    );
  }
}

class _MistakeNote extends StatelessWidget {
  const _MistakeNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => StageNote(
    leading: const StageIconTile.danger(ForgeIcons.warning),
    caption: AppLocalizations.of(context).stageCommonMistake,
    text: text,
  );
}

/// The training week, its [daysPerWeek] on the training days sheet's
/// weekdays, and a new record.
class _MotivationVisual extends StatelessWidget {
  const _MotivationVisual(this.daysPerWeek);

  final int? daysPerWeek;

  @override
  Widget build(BuildContext context) {
    final days = daysPerWeek;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Gap.lg,
      children: [
        StageWeek(
          weekdays: weekdaysFrom(context.watchFirstWeekday()),
          training: {
            if (days != null)
              for (final weekday in ProgramSchedule.suggestedWeekdays(days))
                weekday: null,
          },
        ),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: RecordNote(),
        ),
      ],
    );
  }
}

/// A workout with its minutes and the rest countdown, around its first
/// exercises once [doable] is read.
class _ToolsVisual extends StatelessWidget {
  const _ToolsVisual(this.doable);

  final List<Exercise>? doable;

  @override
  Widget build(BuildContext context) {
    final doable = this.doable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Gap.md,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StageNote(
            leading: const StageIconTile(ForgeIcons.event),
            text: AppLocalizations.of(context).stageSampleWorkoutTime,
          ),
        ),
        if (doable != null && doable.isNotEmpty)
          Flexible(
            child: SingleChildScrollView(
              child: FirstWorkoutSample(doable.take(_toolsShown).toList()),
            ),
          ),
        const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: RestNote(),
        ),
      ],
    );
  }
}

/// The [pictures] of exercises the equipment allows in a grid of
/// [columns], and the [count] line under them once known.
class _EquipmentVisual extends StatelessWidget {
  const _EquipmentVisual({
    required this.pictures,
    required this.columns,
    required this.count,
  });

  final List<Exercise> pictures;
  final int columns;
  final String? count;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Gap.md,
      children: [
        Flexible(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final rows = (pictures.length / columns).ceil();
              final side = [
                (constraints.maxWidth - Gap.sm * (columns - 1)) / columns,
                if (rows > 0)
                  (constraints.maxHeight - Gap.sm * (rows - 1)) / rows,
              ].reduce((a, b) => a < b ? a : b);
              return Wrap(
                alignment: WrapAlignment.center,
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final exercise in pictures)
                    ExerciseThumbnail(exercise, side: side),
                ],
              );
            },
          ),
        ),
        if (count != null) StageNote(text: count),
      ],
    );
  }
}
