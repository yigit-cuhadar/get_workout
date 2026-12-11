import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../profile/domain/obstacle.dart';
import '../../profile/presentation/onboarding_info.dart';
import '../../profile/presentation/profile_questions.dart';
import '../domain/catalogue_queries.dart';

/// An answer, small, over what the plan does about it.
typedef AnswerLine = ({String caption, String title});

/// How "plan being prepared" and the plan page word the answers and what
/// follows from them.
extension PlanAnswers on AppLocalizations {
  /// "plan being prepared"'s lines, each answer that is known: the goal,
  /// the level, the equipment with its [choices] (once counted), the
  /// obstacle, then the [program] chosen (null while it is chosen).
  List<AnswerLine> preparingLines({
    required TrainingProfile profile,
    required Obstacle? obstacle,
    required int? choices,
    required String? program,
  }) => [
    if (profile.goal case final goal?)
      (caption: planPreparingGoal(goalName(goal)), title: _preparingGoal(goal)),
    if (profile.level case final level?)
      (
        caption: levelName(level),
        title: switch (level) {
          Level.beginner => planLevelBeginner,
          Level.intermediate => planLevelIntermediate,
          Level.advanced => planLevelAdvanced,
        },
      ),
    if ((profile.equipment, choices) case (final owned?, final count?))
      (caption: ownedEquipmentName(owned), title: planEquipmentChoices(count)),
    if (obstacle != null)
      (caption: obstacleName(obstacle), title: obstacleDecision(obstacle)),
    (caption: planPreparingProgram, title: program ?? planPreparingChoosing),
  ];

  /// The plan page's "why this plan fits you": a line for each answer the
  /// program matches ([reasons]), the level only beside the days, and the
  /// [obstacle] when known.
  List<AnswerLine> fitLines({
    required TrainingProfile profile,
    required List<MatchReason> reasons,
    required Obstacle? obstacle,
  }) => [
    if (profile.goal case final goal? when reasons.contains(MatchReason.goal))
      (caption: planPreparingGoal(goalName(goal)), title: _fitGoal(goal)),
    if (profile.daysPerWeek case final days?
        when reasons.contains(MatchReason.days))
      (
        caption: switch (profile.level) {
          final level? when reasons.contains(MatchReason.level) =>
            planPreparingDays(days, levelName(level)),
          _ => profileDays(days),
        },
        title: days == 2 ? planFitDaysTwo : planFitDays(days),
      ),
    if (profile.equipment case final owned?
        when reasons.contains(MatchReason.equipment))
      (caption: ownedEquipmentName(owned), title: planFitEquipment),
    if (obstacle != null)
      (caption: obstacleName(obstacle), title: obstacleDecision(obstacle)),
  ];

  /// What the plan does about [obstacle].
  String obstacleDecision(Obstacle obstacle) => switch (obstacle) {
    Obstacle.progress => planObstacleProgress,
    Obstacle.dontKnowWhat => planObstacleDontKnow,
    Obstacle.form => planObstacleForm,
    Obstacle.motivation => planObstacleMotivation,
    Obstacle.time => planObstacleTime,
  };

  String _preparingGoal(Goal goal) => switch (goal) {
    Goal.loseFat => planGoalLoseFat,
    Goal.buildMuscle => planGoalBuildMuscle,
    Goal.getStronger => planGoalGetStronger,
    Goal.generalFitness => planGoalGeneralFitness,
  };

  String _fitGoal(Goal goal) => switch (goal) {
    Goal.loseFat => planFitLoseFat,
    Goal.buildMuscle => planFitBuildMuscle,
    Goal.getStronger => planFitGetStronger,
    Goal.generalFitness => planFitGeneralFitness,
  };
}
