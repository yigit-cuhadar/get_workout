import 'package:forge_account/forge_account.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

import '../../cardio/domain/cardio_type.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../profile/domain/obstacle.dart';
import '../../programs/domain/program.dart';
import '../../subscription/domain/paywall_benefits.dart';
import '../../subscription/domain/paywall_moment.dart';
import '../../workout/domain/exercise_stats.dart';

/// The onboarding steps in the order they show, [index] their position.
enum OnboardingStep {
  welcome('welcome'),
  goal('goal'),
  obstacle('obstacle'),
  level('level'),
  days('days'),
  equipment('equipment'),
  sex('sex'),
  birthYear('birth_year'),
  height('height'),
  weight('weight'),
  targetWeight('target_weight'),
  program('program'),
  tour('tour'),
  permissions('permissions');

  const OnboardingStep(this.code);
  final String code;
}

/// How a workout came to be: a program day, an empty one, or one logged
/// afterwards.
enum WorkoutSource { program, free, past }

/// Where an exercise's page was opened: the Exercises tab, a ready-made
/// program, the workout in progress, or a stored workout being edited.
enum ExerciseViewSource { library, catalogue, workout, history }

enum Calculator {
  calories('calories'),
  bodyFat('body_fat'),
  oneRepMax('one_rep_max'),
  plates('plates'),
  macros('macros'),
  bodyIndices('body_indices');

  const Calculator(this.code);
  final String code;
}

/// What a free user tapped that needs Premium.
enum PremiumFeature {
  generator('generator'),
  premiumProgram('premium_program'),
  programLimit('program_limit'),
  calculators('calculators'),
  warmupAdvanced('warmup_advanced'),
  muscleVolume('muscle_volume'),
  volumeTrend('volume_trend'),
  plates('plates'),
  chartRange('chart_range'),
  bodySeries('body_series'),
  compare('compare'),
  recovery('recovery'),
  progression('progression');

  const PremiumFeature(this.code);
  final String code;
}

/// What the user tapped that opened the paywall, its `feature`: a lock's
/// [PremiumFeature] or one of the app's other entrances. A paywall the app
/// opened by itself has none.
extension type const PaywallOpener(String code) {
  PaywallOpener.lock(PremiumFeature feature) : code = feature.code;

  /// Account's subscription row.
  static const accountRow = PaywallOpener('account_row');

  /// Profile's Premium card.
  static const premiumCard = PaywallOpener('premium_card');

  /// The opener whose [code] is [code]; null for none or one the app does
  /// not know, e.g. from a link.
  static PaywallOpener? parse(String? code) => [
    for (final feature in PremiumFeature.values) PaywallOpener.lock(feature),
    accountRow,
    premiumCard,
  ].where((opener) => opener.code == code).firstOrNull;
}

/// The user property `premium`.
enum PremiumTier { free, trial, premium }

/// How onboarding's program suggestion was left.
enum OnboardingExit {
  /// The suggested program was saved and started.
  started('started'),

  /// The suggested program was saved, to be started on its page (its days
  /// were not loaded yet).
  saved('saved'),

  /// The user's copy of the suggested program already existed; its page
  /// opened.
  existingCopy('existing_copy'),

  /// See others: the catalogue.
  others('others'),

  /// Nothing was suggested.
  noSuggestion('no_suggestion'),

  /// The suggestion was a premium program and the user closed the paywall.
  declined('declined');

  const OnboardingExit(this.code);
  final String code;
}

/// A device permission the app asks for.
enum AppPermission { notifications, health }

/// The answer to a permission the app asked for: [unknown] where the
/// system does not tell (iOS never says whether health data may be read).
enum PermissionResult {
  allowed('allowed'),
  refused('refused'),
  notNow('not_now'),
  unknown('unknown');

  const PermissionResult(this.code);
  final String code;
}

/// What a tapped notification was about.
enum NotificationKind {
  workout('workout'),
  measurement('measurement'),
  announcement('announcement'),
  activeWorkout('active_workout');

  const NotificationKind(this.code);
  final String code;
}

/// The app's analytics: every event, user property and screen of SPEC's
/// event plan, with its name and parameters, in one place. Never fails;
/// drops everything while collection is off ([Telemetry]).
class Analytics implements AccountEvents {
  const Analytics(this._telemetry);
  final Telemetry _telemetry;

  Future<void> screen(String name) => _telemetry.logScreen(name);

  // User properties.

  Future<void> level(Level? level) => _property('level', level?.code);

  Future<void> goal(Goal? goal) => _property('goal', goal?.code);

  Future<void> daysPerWeek(int? days) =>
      _property('days_per_week', days?.toString());

  Future<void> premium(PremiumTier tier) => _property('premium', tier.name);

  Future<void> acquisition({required bool searchAds}) =>
      _property('acquisition', searchAds ? 'apple_search_ads' : 'organic');

  Future<void> hasProgram(bool hasProgram) =>
      _property('has_program', '$hasProgram');

  /// The code of the language the app shows (`AppLanguage.code`).
  Future<void> appLanguage(String code) => _property('app_language', code);

  // Onboarding.

  Future<void> onboardingStart() => _log('onboarding_start');

  Future<void> onboardingStep(OnboardingStep step) =>
      _log('onboarding_step', {'step': step.code, 'index': step.index});

  /// The answer to the obstacle question, each time it is left forward.
  Future<void> onboardingObstacle(Obstacle obstacle) =>
      _log('onboarding_obstacle', {'obstacle': obstacle.code});

  /// [programId]: the ready-made program saved from the suggestion.
  Future<void> onboardingComplete(OnboardingExit exit, {String? programId}) =>
      _log('onboarding_complete', {
        'exit': exit.code,
        'program_id': ?programId,
      });

  /// The user answered the app's request for [permission], or the system's
  /// prompt that followed.
  Future<void> permissionResult(
    AppPermission permission,
    PermissionResult result,
  ) => _log('permission_result', {
    'permission': permission.name,
    'result': result.code,
  });

  // Account: `sign_up` and `login` are forge_analytics' `AccountAnalytics`.

  Future<void> signOut() => _log('sign_out');

  @override
  Future<void> accountDelete() => _log('account_delete');

  // Programs.

  /// [program] started, saved from onboarding's suggestion when
  /// [onboarding]; a ready-made one's id is the catalogue program's.
  Future<void> programStart(Program program, {required bool onboarding}) =>
      _log('program_start', {
        'source': onboarding
            ? 'onboarding'
            : switch (program.origin) {
                ProgramOrigin.catalog => 'catalog',
                ProgramOrigin.generated => 'generator',
                ProgramOrigin.own => 'custom',
              },
        if (program.origin == ProgramOrigin.catalog)
          'program_id': ?program.sourceId,
        'premium': '${program.premium}',
      });

  Future<void> programGenerate({required Goal goal, required int days}) =>
      _log('program_generate', {'goal': goal.code, 'days': days});

  Future<void> programCreate() => _log('program_create');

  Future<void> programEdit() => _log('program_edit');

  // Workout.

  Future<void> workoutStart(WorkoutSource source) =>
      _log('workout_start', {'source': source.name});

  /// [workoutCount]: the user's workouts with this one; null when it
  /// could not be counted. [selfEnded]: it ended by itself, idle.
  Future<void> workoutComplete({
    required WorkoutSource source,
    required Duration duration,
    required int exercises,
    required int sets,
    required int records,
    required bool selfEnded,
    int? workoutCount,
  }) => _log('workout_complete', {
    'source': source.name,
    'duration_min': duration.inMinutes,
    'exercises': exercises,
    'sets': sets,
    'records': records,
    'self_ended': '$selfEnded',
    'workout_count': ?workoutCount,
  });

  Future<void> firstWorkoutComplete() => _log('first_workout_complete');

  Future<void> workoutDiscard() => _log('workout_discard');

  Future<void> personalRecord(String exerciseId, RecordKind kind) =>
      _log('personal_record', {'exercise_id': exerciseId, 'kind': kind.code});

  Future<void> restSkip() => _log('rest_skip');

  // Library and model.

  Future<void> muscleSelect(Muscle muscle) =>
      _log('muscle_select', {'muscle': muscle.code});

  Future<void> exerciseView(String exerciseId, ExerciseViewSource from) =>
      _log('exercise_view', {'exercise_id': exerciseId, 'from': from.name});

  Future<void> exerciseSearch() => _log('exercise_search');

  Future<void> customExerciseCreate() => _log('custom_exercise_create');

  // Body and progress.

  Future<void> weightLog() => _log('weight_log');

  Future<void> measurementDaySave({required int photos}) =>
      _log('measurement_day_save', {'photos': photos});

  Future<void> cardioLog(CardioType kind) =>
      _log('cardio_log', {'kind': kind.code});

  Future<void> calculatorUse(Calculator calculator) =>
      _log('calculator_use', {'calculator': calculator.code});

  Future<void> stepsConnect({required bool granted}) =>
      _log('steps_connect', {'granted': '$granted'});

  // Monetization.

  /// The A/B test's activation event: the paywall showed its plans, those
  /// of the store's [offering] (null: the store named none). [opener]
  /// (here and in the other paywall events): what the user tapped to open
  /// it; null when the app opened it.
  Future<void> paywallView({
    required PaywallLayout layout,
    required PaywallBenefits benefits,
    required PaywallMoment? moment,
    required PaywallOpener? opener,
    required String? offering,
  }) => _log('paywall_view', {
    'layout': layout.code,
    'benefits': benefits.code,
    'moment': _moment(moment),
    'feature': ?opener?.code,
    'offering': ?offering,
  });

  /// The paywall's plans could not be loaded.
  Future<void> paywallLoadFail({
    required PaywallMoment? moment,
    required PaywallOpener? opener,
  }) => _log('paywall_load_fail', {
    'moment': _moment(moment),
    'feature': ?opener?.code,
  });

  Future<void> paywallClose({
    required PaywallMoment? moment,
    required PaywallOpener? opener,
  }) => _log('paywall_close', {
    'moment': _moment(moment),
    'feature': ?opener?.code,
  });

  /// The A/B test's goal: a plan bought, or its trial started ([trial]),
  /// on the paywall. The plan is its period, the same on both stores (their
  /// product ids differ).
  Future<void> paywallPurchase({
    required PlanPeriod plan,
    required bool trial,
    required PaywallLayout layout,
    required PaywallBenefits benefits,
    required PaywallMoment? moment,
    required PaywallOpener? opener,
  }) => _log('paywall_purchase', {
    'plan': plan.name,
    'trial': '$trial',
    'layout': layout.code,
    'benefits': benefits.code,
    'moment': _moment(moment),
    'feature': ?opener?.code,
  });

  /// A purchase on the paywall that ended without Premium, for [reason].
  Future<void> paywallPurchaseFail({
    required PurchaseMiss reason,
    required PlanPeriod plan,
    required PaywallLayout layout,
    required PaywallBenefits benefits,
    required PaywallMoment? moment,
    required PaywallOpener? opener,
  }) => _log('paywall_purchase_fail', {
    'reason': reason.code,
    'plan': plan.name,
    'layout': layout.code,
    'benefits': benefits.code,
    'moment': _moment(moment),
    'feature': ?opener?.code,
  });

  Future<void> restore({required bool premium}) =>
      _log('restore', {'premium': '$premium'});

  Future<void> premiumLockTap(PremiumFeature feature) =>
      _log('premium_lock_tap', {'feature': feature.code});

  Future<void> manageSubscription() => _log('manage_subscription');

  // Engagement.

  Future<void> notificationOpen(NotificationKind kind) =>
      _log('notification_tap', {'kind': kind.code});

  Future<void> reviewPrompt() => _log('review_prompt');

  Future<void> feedbackSend() => _log('feedback_send');

  /// A paywall the user opened has no moment.
  static String _moment(PaywallMoment? moment) => switch (moment) {
    null => 'user',
    PaywallMoment.onboarding => 'onboarding',
    PaywallMoment.workoutDone => 'workout_done',
    PaywallMoment.appOpen => 'app_open',
  };

  Future<void> _log(String name, [Map<String, Object> parameters = const {}]) =>
      _telemetry.logEvent(name, parameters);

  Future<void> _property(String name, String? value) =>
      _telemetry.setUserProperty(name, value);
}
