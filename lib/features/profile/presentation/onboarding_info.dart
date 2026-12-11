import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_queries.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/widgets/exercise_thumbnail.dart';
import '../domain/obstacle.dart';
import '../domain/user_profile.dart';
import 'profile_form_cubit.dart';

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
          onChanged: cubit.setObstacle,
        ),
      ),
    );
  }
}

/// The page about the answer to [question] that onboarding shows before the
/// next question ([ProfileFormState.hasInfo]): what the app does with it.
class OnboardingInfo extends StatelessWidget {
  const OnboardingInfo(this.question, {super.key});

  final FormQuestion question;

  /// Exercise pictures shown with the equipment.
  static const _pictures = 3;

  static const double _iconSize = 64;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.read<ProfileFormCubit>().state;
    final answers = state.answers;
    final owned = answers.equipment ?? const <Equipment>{};
    final catalogue = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => exercises,
        _ => null,
      },
    );
    // Catalogue exercises come by popularity.
    final doable = catalogue == null ? null : doableExercises(catalogue, owned);
    Widget icon(ForgeIconData data) => ForgeIcon(
      data,
      size: _iconSize,
      color: ForgeStyle.of(context).colors.accent,
    );
    final slide = switch (question) {
      ObstacleQuestion() => switch (state.obstacle) {
        final obstacle? => _obstacle(l10n, obstacle, doable, icon),
        null => null,
      },
      FieldQuestion(:final field) => switch (field) {
        ProfileField.level => switch (answers.level) {
          final level? => IntroSlide(
            visual: icon(ForgeIcons.trendingUp),
            title: switch (level) {
              Level.beginner => l10n.levelInfoBeginnerTitle,
              Level.intermediate => l10n.levelInfoIntermediateTitle,
              Level.advanced => l10n.levelInfoAdvancedTitle,
            },
            body: switch (level) {
              Level.beginner => l10n.levelInfoBeginnerBody,
              Level.intermediate => l10n.levelInfoIntermediateBody,
              Level.advanced => l10n.levelInfoAdvancedBody,
            },
          ),
          null => null,
        },
        ProfileField.daysPerWeek => switch (answers.daysPerWeek) {
          final days? => IntroSlide(
            visual: _BigNumber('$days', l10n.daysInfoUnit(days)),
            title: _daysTitle(l10n, days),
            body: _daysBody(l10n, days),
          ),
          null => null,
        },
        ProfileField.equipment => IntroSlide(
          visual: doable == null
              ? icon(ForgeIcons.fitnessCenter)
              : ExercisePictures(doable.take(_pictures).toList()),
          title: doable == null
              ? l10n.equipmentInfoTitle
              : l10n.equipmentInfoCount(doable.length),
          body: l10n.equipmentInfoBody,
        ),
        ProfileField.goal ||
        ProfileField.sex ||
        ProfileField.birthYear ||
        ProfileField.height ||
        ProfileField.weight ||
        ProfileField.targetWeight => null,
      },
    };
    return slide ?? const SizedBox.shrink();
  }

  static IntroSlide _obstacle(
    AppLocalizations l10n,
    Obstacle obstacle,
    List<Exercise>? doable,
    Widget Function(ForgeIconData icon) icon,
  ) {
    final picture = doable?.firstOrNull;
    return IntroSlide(
      visual: switch (obstacle) {
        Obstacle.dontKnowWhat || Obstacle.form when picture != null =>
          ExercisePictures([picture], side: ExercisePictures.large),
        Obstacle.dontKnowWhat => icon(ForgeIcons.lightbulb),
        Obstacle.form => icon(ForgeIcons.fitnessCenter),
        Obstacle.motivation => icon(ForgeIcons.emojiEvents),
        Obstacle.progress => icon(ForgeIcons.showChart),
        Obstacle.time => icon(ForgeIcons.timer),
      },
      title: switch (obstacle) {
        Obstacle.dontKnowWhat => l10n.obstacleInfoDontKnowTitle,
        Obstacle.form => l10n.obstacleInfoFormTitle,
        Obstacle.motivation => l10n.obstacleInfoMotivationTitle,
        Obstacle.progress => l10n.obstacleInfoProgressTitle,
        Obstacle.time => l10n.obstacleInfoTimeTitle,
      },
      body: switch (obstacle) {
        Obstacle.dontKnowWhat => l10n.obstacleInfoDontKnowBody,
        Obstacle.form => l10n.obstacleInfoFormBody,
        Obstacle.motivation => l10n.obstacleInfoMotivationBody,
        Obstacle.progress => l10n.obstacleInfoProgressBody,
        Obstacle.time => l10n.obstacleInfoTimeBody,
      },
    );
  }

  static String _daysTitle(AppLocalizations l10n, int days) => switch (days) {
    2 => l10n.daysInfoTitle2,
    3 => l10n.daysInfoTitle3,
    4 => l10n.daysInfoTitle4,
    5 => l10n.daysInfoTitle5,
    _ => l10n.daysInfoTitle6,
  };

  static String _daysBody(AppLocalizations l10n, int days) => switch (days) {
    2 => l10n.daysInfoBody2,
    3 => l10n.daysInfoBody3,
    4 => l10n.daysInfoBody4,
    5 => l10n.daysInfoBody5,
    _ => l10n.daysInfoBody6,
  };
}

/// A large [figure] in the accent colour over its [unit].
class _BigNumber extends StatelessWidget {
  const _BigNumber(this.figure, this.unit);

  final String figure;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          figure,
          style: text.displayLarge!.copyWith(color: style.colors.accent),
        ),
        Text(
          unit,
          style: text.bodyMedium!.copyWith(color: style.colors.inkMuted),
        ),
      ],
    );
  }
}

/// [exercises]' still pictures in a row, [side] each.
class ExercisePictures extends StatelessWidget {
  const ExercisePictures(this.exercises, {super.key, this.side = _small});

  final List<Exercise> exercises;
  final double side;

  static const double _small = 88;
  static const double large = 160;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Gap.sm,
    children: [
      for (final exercise in exercises) ExerciseThumbnail(exercise, side: side),
    ],
  );
}
