import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';
import 'package:get_workout/features/analytics/domain/analytics.dart';
import 'package:get_workout/features/cardio/domain/cardio_type.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/subscription/domain/paywall_benefits.dart';
import 'package:get_workout/features/subscription/domain/paywall_moment.dart';
import 'package:get_workout/features/workout/domain/exercise_stats.dart';

import '../../fake_analytics.dart';

void main() {
  late RecordingTelemetry telemetry;
  late Analytics analytics;

  setUp(() {
    telemetry = RecordingTelemetry();
    analytics = Analytics(telemetry);
  });

  Future<List<Object>> logged(Future<void> Function() log) async {
    await log();
    return telemetry.logged.single;
  }

  test('onboarding steps carry their code and place', () async {
    expect(
      await logged(() => analytics.onboardingStep(OnboardingStep.welcome)),
      [
        'onboarding_step',
        {'step': 'welcome', 'index': 0},
      ],
    );
    telemetry.events.clear();
    expect(
      await logged(() => analytics.onboardingStep(OnboardingStep.birthYear)),
      [
        'onboarding_step',
        {'step': 'birth_year', 'index': 7},
      ],
    );
    telemetry.events.clear();
    expect(
      await logged(() => analytics.onboardingStep(OnboardingStep.program)),
      [
        'onboarding_step',
        {'step': 'program', 'index': 11},
      ],
    );
  });

  test('the obstacle answer carries its code', () async {
    expect(await logged(() => analytics.onboardingObstacle(Obstacle.time)), [
      'onboarding_obstacle',
      {'obstacle': 'time'},
    ]);
  });

  test(
    'onboarding completes with its way out, and the saved program',
    () async {
      await analytics.onboardingComplete(
        OnboardingExit.started,
        programId: 'cat_1',
      );
      await analytics.onboardingComplete(OnboardingExit.noSuggestion);
      expect(telemetry.logged, [
        [
          'onboarding_complete',
          {'exit': 'started', 'program_id': 'cat_1'},
        ],
        [
          'onboarding_complete',
          {'exit': 'no_suggestion'},
        ],
      ]);
      expect(
        [for (final exit in OnboardingExit.values) exit.code],
        [
          'started',
          'saved',
          'existing_copy',
          'others',
          'no_suggestion',
          'declined',
        ],
      );
    },
  );

  test('a permission answer names the permission and its result', () async {
    await analytics.permissionResult(
      AppPermission.notifications,
      PermissionResult.notNow,
    );
    await analytics.permissionResult(
      AppPermission.health,
      PermissionResult.unknown,
    );
    expect(telemetry.logged, [
      [
        'permission_result',
        {'permission': 'notifications', 'result': 'not_now'},
      ],
      [
        'permission_result',
        {'permission': 'health', 'result': 'unknown'},
      ],
    ]);
  });

  group('program_start', () {
    Program program(ProgramOrigin origin, {String? sourceId}) => Program(
      id: 'p1',
      name: 'Push',
      origin: origin,
      sourceId: sourceId,
      days: const [],
      premium: true,
    );

    test('a ready-made one carries its catalogue id', () async {
      await analytics.programStart(
        program(ProgramOrigin.catalog, sourceId: 'cat_1'),
        onboarding: false,
      );
      expect(telemetry.logged.single, [
        'program_start',
        {'source': 'catalog', 'program_id': 'cat_1', 'premium': 'true'},
      ]);
    });

    test('generated and own ones carry no id; onboarding wins', () async {
      await analytics.programStart(
        program(ProgramOrigin.generated),
        onboarding: false,
      );
      await analytics.programStart(
        program(ProgramOrigin.own),
        onboarding: false,
      );
      await analytics.programStart(
        program(ProgramOrigin.catalog, sourceId: 'cat_1'),
        onboarding: true,
      );
      expect(telemetry.logged, [
        [
          'program_start',
          {'source': 'generator', 'premium': 'true'},
        ],
        [
          'program_start',
          {'source': 'custom', 'premium': 'true'},
        ],
        [
          'program_start',
          {'source': 'onboarding', 'program_id': 'cat_1', 'premium': 'true'},
        ],
      ]);
    });
  });

  test('a generation carries the goal and the days', () async {
    expect(
      await logged(
        () => analytics.programGenerate(goal: Goal.loseFat, days: 3),
      ),
      [
        'program_generate',
        {'goal': 'lose_fat', 'days': 3},
      ],
    );
  });

  test('a finished workout carries its numbers in whole minutes', () async {
    await analytics.workoutComplete(
      source: WorkoutSource.program,
      duration: const Duration(minutes: 52, seconds: 40),
      exercises: 5,
      sets: 18,
      records: 2,
      selfEnded: false,
      workoutCount: 7,
    );
    await analytics.workoutComplete(
      source: WorkoutSource.free,
      duration: const Duration(minutes: 3),
      exercises: 1,
      sets: 1,
      records: 0,
      selfEnded: true,
    );
    expect(telemetry.logged, [
      [
        'workout_complete',
        {
          'source': 'program',
          'duration_min': 52,
          'exercises': 5,
          'sets': 18,
          'records': 2,
          'self_ended': 'false',
          'workout_count': 7,
        },
      ],
      [
        'workout_complete',
        {
          'source': 'free',
          'duration_min': 3,
          'exercises': 1,
          'sets': 1,
          'records': 0,
          'self_ended': 'true',
        },
      ],
    ]);
  });

  test('content values use their codes', () async {
    await analytics.personalRecord('ex_squat', RecordKind.bestE1rm);
    await analytics.muscleSelect(Muscle.values.first);
    await analytics.exerciseView('ex_squat', ExerciseViewSource.catalogue);
    await analytics.cardioLog(CardioType.outdoorRun);
    await analytics.calculatorUse(Calculator.oneRepMax);
    for (final feature in [
      PremiumFeature.premiumProgram,
      PremiumFeature.programLimit,
      PremiumFeature.calculators,
      PremiumFeature.warmupAdvanced,
      PremiumFeature.muscleVolume,
      PremiumFeature.volumeTrend,
      PremiumFeature.plates,
      PremiumFeature.chartRange,
      PremiumFeature.bodySeries,
      PremiumFeature.compare,
      PremiumFeature.recovery,
      PremiumFeature.progression,
    ]) {
      await analytics.premiumLockTap(feature);
    }
    await analytics.notificationOpen(NotificationKind.activeWorkout);
    expect(telemetry.logged, [
      [
        'personal_record',
        {'exercise_id': 'ex_squat', 'kind': 'bestE1rm'},
      ],
      [
        'muscle_select',
        {'muscle': Muscle.values.first.code},
      ],
      [
        'exercise_view',
        {'exercise_id': 'ex_squat', 'from': 'catalogue'},
      ],
      [
        'cardio_log',
        {'kind': 'outdoor_run'},
      ],
      [
        'calculator_use',
        {'calculator': 'one_rep_max'},
      ],
      for (final code in [
        'premium_program',
        'program_limit',
        'calculators',
        'warmup_advanced',
        'muscle_volume',
        'volume_trend',
        'plates',
        'chart_range',
        'body_series',
        'compare',
        'recovery',
        'progression',
      ])
        [
          'premium_lock_tap',
          {'feature': code},
        ],
      [
        'notification_tap',
        {'kind': 'active_workout'},
      ],
    ]);
  });

  test('flags are strings, as Analytics takes no booleans', () async {
    await analytics.stepsConnect(granted: true);
    await analytics.restore(premium: false);
    await analytics.measurementDaySave(photos: 2);
    expect(telemetry.logged, [
      [
        'steps_connect',
        {'granted': 'true'},
      ],
      [
        'restore',
        {'premium': 'false'},
      ],
      [
        'measurement_day_save',
        {'photos': 2},
      ],
    ]);
  });

  test('paywall events keep the A/B names and name the moment and what '
      'opened it', () async {
    await analytics.paywallView(
      layout: PaywallLayout.cards,
      benefits: PaywallBenefits.rows,
      moment: null,
      opener: PaywallOpener.lock(PremiumFeature.plates),
      offering: null,
    );
    await analytics.paywallView(
      layout: PaywallLayout.list,
      benefits: PaywallBenefits.table,
      moment: PaywallMoment.workoutDone,
      opener: null,
      offering: 'default',
    );
    await analytics.paywallPurchase(
      plan: PlanPeriod.yearly,
      trial: true,
      layout: PaywallLayout.single,
      benefits: PaywallBenefits.rows,
      moment: PaywallMoment.appOpen,
      opener: null,
    );
    await analytics.paywallPurchaseFail(
      reason: PurchaseMiss.cancelled,
      plan: PlanPeriod.monthly,
      layout: PaywallLayout.cards,
      benefits: PaywallBenefits.rows,
      moment: null,
      opener: PaywallOpener.accountRow,
    );
    await analytics.paywallClose(
      moment: null,
      opener: PaywallOpener.premiumCard,
    );
    await analytics.paywallLoadFail(
      moment: PaywallMoment.onboarding,
      opener: null,
    );
    await analytics.paywallLoadFail(
      moment: null,
      opener: PaywallOpener.lock(PremiumFeature.compare),
    );
    expect(telemetry.logged, [
      [
        'paywall_view',
        {
          'layout': 'b',
          'benefits': 'rows',
          'moment': 'user',
          'feature': 'plates',
        },
      ],
      [
        'paywall_view',
        {
          'layout': 'a',
          'benefits': 'table',
          'moment': 'workout_done',
          'offering': 'default',
        },
      ],
      [
        'paywall_purchase',
        {
          'plan': 'yearly',
          'trial': 'true',
          'layout': 'c',
          'benefits': 'rows',
          'moment': 'app_open',
        },
      ],
      [
        'paywall_purchase_fail',
        {
          'reason': 'cancelled',
          'plan': 'monthly',
          'layout': 'b',
          'benefits': 'rows',
          'moment': 'user',
          'feature': 'account_row',
        },
      ],
      [
        'paywall_close',
        {'moment': 'user', 'feature': 'premium_card'},
      ],
      [
        'paywall_load_fail',
        {'moment': 'onboarding'},
      ],
      [
        'paywall_load_fail',
        {'moment': 'user', 'feature': 'compare'},
      ],
    ]);
  });

  test('an opener is read back only from a code the app knows', () {
    expect(
      PaywallOpener.parse('plates'),
      PaywallOpener.lock(PremiumFeature.plates),
    );
    expect(PaywallOpener.parse('account_row'), PaywallOpener.accountRow);
    expect(PaywallOpener.parse('premium_card'), PaywallOpener.premiumCard);
    expect(PaywallOpener.parse('anything'), isNull);
    expect(PaywallOpener.parse(null), isNull);
  });

  test('events without parameters', () async {
    for (final log in [
      analytics.onboardingStart,
      analytics.signOut,
      analytics.accountDelete,
      analytics.programCreate,
      analytics.programEdit,
      analytics.firstWorkoutComplete,
      analytics.workoutDiscard,
      analytics.restSkip,
      analytics.exerciseSearch,
      analytics.customExerciseCreate,
      analytics.weightLog,
      analytics.manageSubscription,
      analytics.reviewPrompt,
      analytics.feedbackSend,
    ]) {
      await log();
    }
    expect(telemetry.names, [
      'onboarding_start',
      'sign_out',
      'account_delete',
      'program_create',
      'program_edit',
      'first_workout_complete',
      'workout_discard',
      'rest_skip',
      'exercise_search',
      'custom_exercise_create',
      'weight_log',
      'manage_subscription',
      'review_prompt',
      'feedback_send',
    ]);
    expect(telemetry.events.every((event) => event.$2.isEmpty), isTrue);
  });

  test('user properties', () async {
    await analytics.level(Level.intermediate);
    await analytics.goal(null);
    await analytics.daysPerWeek(4);
    await analytics.premium(PremiumTier.trial);
    await analytics.acquisition(searchAds: true);
    await analytics.hasProgram(false);
    await analytics.appLanguage('zh-Hant');
    await analytics.screen('program_detail');
    expect(telemetry.properties, {
      'level': 'intermediate',
      'goal': null,
      'days_per_week': '4',
      'premium': 'trial',
      'acquisition': 'apple_search_ads',
      'has_program': 'false',
      'app_language': 'zh-Hant',
    });
    expect(telemetry.screens, ['program_detail']);
  });
}
