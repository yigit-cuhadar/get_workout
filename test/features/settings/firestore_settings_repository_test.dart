import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/body/domain/body_entry.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/settings/data/firestore_settings_repository.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';

import '../../user_document_snapshots.dart';

void main() {
  const defaults = UserSettings(
    weightUnit: WeightUnit.lb,
    lengthUnit: LengthUnit.inch,
  );
  late FakeFirebaseFirestore firestore;
  late FirestoreSettingsRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreSettingsRepository(
      firestore,
      defaults: defaults,
      isGuest: (_) => false,
      deletionUnderway: DeletionUnderway(),
    );
  });

  DocumentReference<Map<String, dynamic>> user() =>
      firestore.collection('users').doc('u1');

  /// Saves [settings] over what is stored, as the app shows it.
  Future<Result<void>> save(UserSettings settings) async =>
      repository.saveSettings(
        'u1',
        settings,
        from: await repository.watchSettings('u1').first,
      );

  test('a missing document gives the defaults', () async {
    expect(await repository.watchSettings('u1').first, defaults);
  });

  test('offline, an account never loaded here has no settings yet', () async {
    final snapshots = UserDocumentSnapshots();
    final settings = FirestoreSettingsRepository(
      snapshots.firestore,
      defaults: defaults,
      isGuest: (_) => false,
      deletionUnderway: DeletionUnderway(),
    ).watchSettings('u1').first;
    final fails = expectLater(settings, throwsA(isA<NetworkFailure>()));
    snapshots.add(null, cached: true);
    await fails;
  });

  test('a document without a settings map gives the defaults', () async {
    await user().set({'favoriteExerciseIds': <String>[]});
    expect(await repository.watchSettings('u1').first, defaults);
  });

  test('missing or unknown codes fall back to the defaults', () async {
    await user().set({
      'settings': {'weightUnit': 'kg', 'lengthUnit': 'furlong'},
    });
    expect(
      await repository.watchSettings('u1').first,
      defaults.copyWith(weightUnit: WeightUnit.kg),
    );
  });

  test('a scale picked is stored with its question, on whatever stands '
      'stored; the question alone leaves the scale', () async {
    final asked = defaults.copyWith(effortScale: EffortScale.rpe);
    await repository.saveSettings('u1', asked, from: defaults);
    expect((await user().get()).data(), {
      'settings': {'effortScale': 'rpe', 'askEffort': true},
    });
    await user().delete();
    await repository.saveSettings(
      'u1',
      asked.copyWith(askEffort: false),
      from: asked,
    );
    expect((await user().get()).data(), {
      'settings': {'askEffort': false},
    });
  });

  test('the effort scale reads its codes, by feel when unknown', () async {
    await user().set({
      'settings': {'effortScale': 'rir'},
    });
    expect(
      (await repository.watchSettings('u1').first).effortScale,
      EffortScale.rir,
    );
    await user().set({
      'settings': {'effortScale': 'borg'},
    });
    expect(
      (await repository.watchSettings('u1').first).effortScale,
      EffortScale.byFeel,
    );
  });

  test('the effort scale "off" of older versions reads as by feel', () async {
    // Other defaults, so by feel can only come from the stored code.
    final rpeByDefault = FirestoreSettingsRepository(
      firestore,
      defaults: defaults.copyWith(effortScale: EffortScale.rpe),
      isGuest: (_) => false,
      deletionUnderway: DeletionUnderway(),
    );
    for (final code in ['off', 'feel']) {
      await user().set({
        'settings': {'effortScale': code},
      });
      expect(
        (await rpeByDefault.watchSettings('u1').first).effortScale,
        EffortScale.byFeel,
      );
    }
  });

  test('save writes what changed, with stored codes', () async {
    const settings = UserSettings(
      weightUnit: WeightUnit.kg,
      lengthUnit: LengthUnit.inch,
      themePreference: ThemePreference.dark,
      effortScale: EffortScale.rpe,
      askEffort: false,
      restTimer: RestTimerSettings(defaultS: 120),
    );

    final result = await save(settings);

    expect(result.isOk, isTrue);
    expect((await user().get()).data(), {
      'settings': {
        'weightUnit': 'kg',
        'themeMode': 'dark',
        'effortScale': 'rpe',
        'askEffort': false,
        'restTimer': {'defaultS': 120},
      },
    });
    expect(await repository.watchSettings('u1').first, settings);
  });

  test('a change made on the defaults keeps all that is stored', () async {
    final own = {
      'weightUnit': 'kg',
      'language': 'de',
      'barWeightKg': 15.0,
      'plates': [
        {'weightKg': 20.0, 'pairs': 2},
      ],
      'trackedMeasurements': ['neck'],
      'stepGoal': 7000,
      'restTimer': {'enabled': false, 'defaultS': 60, 'alert': 'off'},
      'reminders': {
        'workout': {'enabled': true, 'minute': 420},
      },
    };
    await user().set({'settings': own});

    await repository.saveSettings(
      'u1',
      defaults.copyWith(
        themePreference: ThemePreference.dark,
        restTimer: const RestTimerSettings(notify: true),
      ),
      from: defaults,
    );

    expect((await user().get()).data()!['settings'], {
      ...own,
      'themeMode': 'dark',
      'restTimer': {
        'enabled': false,
        'defaultS': 60,
        'alert': 'off',
        'notify': true,
      },
    });
  });

  test('without a change nothing is written', () async {
    await repository.saveSettings(
      'u1',
      defaults.copyWith(seenTips: {Tip.effort}, progressionSteps: {'e': 1}),
      from: defaults,
    );
    expect((await user().get()).exists, isFalse);
  });

  test('the effort question is asked unless turned off', () async {
    await user().set({
      'settings': {'effortScale': 'rir'},
    });
    expect((await repository.watchSettings('u1').first).askEffort, isTrue);
  });

  group('progression', () {
    test('reads as suggest when absent or unknown', () async {
      expect(
        (await repository.watchSettings('u1').first).progression,
        ProgressionMode.suggest,
      );
      await user().set({
        'settings': {'progression': 'later'},
      });
      expect(
        (await repository.watchSettings('u1').first).progression,
        ProgressionMode.suggest,
      );
    });

    test('is stored as a code and read back, suggest as no value', () async {
      for (final (mode, code) in [
        (ProgressionMode.off, 'off'),
        (ProgressionMode.autofill, 'autofill'),
      ]) {
        await save(
          UserSettings(
            weightUnit: WeightUnit.kg,
            lengthUnit: LengthUnit.cm,
            progression: mode,
          ),
        );
        final settings = (await user().get()).data()!['settings'] as Map;
        expect(settings['progression'], code);
        expect((await repository.watchSettings('u1').first).progression, mode);
      }
      await save(
        const UserSettings(
          weightUnit: WeightUnit.kg,
          lengthUnit: LengthUnit.cm,
        ),
      );
      final settings = (await user().get()).data()!['settings'] as Map;
      expect(settings.containsKey('progression'), isFalse);
    });

    test(
      'a step is written per exercise beside the settings, and removed',
      () async {
        await save(
          const UserSettings(
            weightUnit: WeightUnit.kg,
            lengthUnit: LengthUnit.cm,
          ),
        );
        expect(
          (await repository.saveProgressionStep('u1', 'squat', 2)).isOk,
          isTrue,
        );
        await repository.saveProgressionStep('u1', 'bench', 1.25);
        expect((await user().get()).data()!['progressionSteps'], {
          'squat': 2,
          'bench': 1.25,
        });
        expect((await repository.watchSettings('u1').first).progressionSteps, {
          'squat': 2.0,
          'bench': 1.25,
        });

        await repository.saveProgressionStep('u1', 'squat', null);
        expect((await user().get()).data()!['progressionSteps'], {
          'bench': 1.25,
        });
      },
    );

    test('saving the settings keeps the steps', () async {
      await repository.saveProgressionStep('u1', 'squat', 2);
      await save(
        const UserSettings(
          weightUnit: WeightUnit.lb,
          lengthUnit: LengthUnit.cm,
        ),
      );
      expect((await user().get()).data()!['progressionSteps'], {'squat': 2});
    });

    test('unusable steps are dropped', () async {
      await user().set({
        'progressionSteps': {
          'squat': 2.5,
          'bad': -1,
          'zero': 0,
          'text': '5',
          'nan': double.nan,
        },
      });
      expect((await repository.watchSettings('u1').first).progressionSteps, {
        'squat': 2.5,
      });
      await user().set({'progressionSteps': 'x'});
      expect(
        (await repository.watchSettings('u1').first).progressionSteps,
        isEmpty,
      );
    });
  });

  group('week start', () {
    test('is stored as a code and read back', () async {
      for (final start in [
        WeekStart.monday,
        WeekStart.sunday,
        WeekStart.saturday,
      ]) {
        final settings = defaults.copyWith(weekStart: start);
        await save(settings);
        expect(
          ((await user().get()).data()!['settings'] as Map)['weekStart'],
          start.name,
        );
        expect(await repository.watchSettings('u1').first, settings);
      }
    });

    test('automatic is not stored', () async {
      await user().set({
        'settings': {'weekStart': 'sunday'},
      });

      await save(defaults);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored.containsKey('weekStart'), isFalse);
      expect(
        (await repository.watchSettings('u1').first).weekStart,
        WeekStart.automatic,
      );
    });

    test('missing, unknown or malformed reads as automatic', () async {
      for (final raw in [null, 'friday', 'automatic', 1]) {
        await user().set({
          'settings': {'weekStart': raw},
        });
        expect(
          (await repository.watchSettings('u1').first).weekStart,
          WeekStart.automatic,
          reason: '$raw',
        );
      }
    });
  });

  group('language', () {
    test('is stored as a language code and read back', () async {
      for (final (language, code) in [
        (AppLanguage.english, 'en'),
        (AppLanguage.turkish, 'tr'),
        (AppLanguage.portuguese, 'pt'),
        (AppLanguage.japanese, 'ja'),
      ]) {
        final settings = defaults.copyWith(language: language);
        await save(settings);
        expect(
          ((await user().get()).data()!['settings'] as Map)['language'],
          code,
        );
        expect(await repository.watchSettings('u1').first, settings);
      }
    });

    test('automatic is not stored', () async {
      await user().set({
        'settings': {'language': 'tr'},
      });

      await save(defaults);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored.containsKey('language'), isFalse);
      expect(
        (await repository.watchSettings('u1').first).language,
        AppLanguage.automatic,
      );
    });

    test('missing, unknown or malformed reads as automatic', () async {
      for (final raw in [null, 'zh', 'automatic', 'TR', 'pt_BR', 1]) {
        await user().set({
          'settings': {'language': raw},
        });
        expect(
          (await repository.watchSettings('u1').first).language,
          AppLanguage.automatic,
          reason: '$raw',
        );
      }
    });
  });

  group('reminders', () {
    test('are stored and read back', () async {
      final settings = defaults.copyWith(
        workoutReminder: const WorkoutReminderSettings(
          enabled: true,
          minute: 1110,
        ),
        measurementReminder: MeasurementReminderSettings(
          enabled: true,
          everyWeeks: 2,
          from: CalendarDate(2026, 11, 15),
          minute: 600,
        ),
      );

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['reminders'], {
        'workout': {'enabled': true, 'minute': 1110},
        'measurement': {
          'enabled': true,
          'everyWeeks': 2,
          'from': '2026-11-15',
          'minute': 600,
        },
      });
      expect(await repository.watchSettings('u1').first, settings);
    });

    test('missing or malformed values read as the defaults', () async {
      await user().set({
        'settings': {
          'reminders': {
            'workout': {'enabled': 'yes', 'minute': 'noon'},
            'measurement': {'enabled': 1, 'everyWeeks': 'often', 'from': 'x'},
          },
        },
      });
      final read = await repository.watchSettings('u1').first;
      expect(read.workoutReminder, const WorkoutReminderSettings());
      expect(read.measurementReminder, const MeasurementReminderSettings());
    });

    test('times are clamped and a cadence not offered rounds up', () async {
      await user().set({
        'settings': {
          'reminders': {
            'workout': {'minute': 5000},
            'measurement': {'minute': -3, 'everyWeeks': 3},
          },
        },
      });
      final read = await repository.watchSettings('u1').first;
      expect(read.workoutReminder.minute, ReminderTime.max);
      expect(read.measurementReminder.minute, 0);
      expect(read.measurementReminder.everyWeeks, 4);
    });
  });

  group('keep screen on', () {
    test('is stored and read back', () async {
      final settings = defaults.copyWith(keepScreenOn: false);

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['keepScreenOn'], false);
      expect(await repository.watchSettings('u1').first, settings);
    });

    test('anything but a bool reads as on', () async {
      await user().set({
        'settings': {'keepScreenOn': 'no'},
      });
      expect((await repository.watchSettings('u1').first).keepScreenOn, true);
    });
  });

  group('plates in the workout', () {
    test('are stored only when off or folded, and read back', () async {
      final settings = defaults.copyWith(
        platesInWorkout: false,
        platesCollapsed: true,
      );

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['platesInWorkout'], false);
      expect(stored['platesCollapsed'], true);
      expect(await repository.watchSettings('u1').first, settings);
    });

    test(
      'are absent when on and open, which clears an earlier write',
      () async {
        await save(
          defaults.copyWith(platesInWorkout: false, platesCollapsed: true),
        );

        await save(
          defaults.copyWith(platesInWorkout: true, platesCollapsed: false),
        );

        final stored = (await user().get()).data()!['settings'] as Map;
        expect(stored.containsKey('platesInWorkout'), isFalse);
        expect(stored.containsKey('platesCollapsed'), isFalse);
        final read = await repository.watchSettings('u1').first;
        expect(read.platesInWorkout, true);
        expect(read.platesCollapsed, false);
      },
    );

    test(
      'anything but false reads as shown, anything but true as open',
      () async {
        await user().set({
          'settings': {'platesInWorkout': 'no', 'platesCollapsed': 1},
        });
        final read = await repository.watchSettings('u1').first;
        expect(read.platesInWorkout, true);
        expect(read.platesCollapsed, false);
      },
    );
  });

  group('Strength card exercise', () {
    test('is stored only when picked, and read back', () async {
      final picked = defaults.withStrengthCardExercise('bench_press');

      await save(picked);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['strengthCardExerciseId'], 'bench_press');
      expect(await repository.watchSettings('u1').first, picked);
    });

    test('automatic is absent, which clears an earlier pick', () async {
      await save(defaults.withStrengthCardExercise('bench_press'));

      await save(defaults.withStrengthCardExercise(null));

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored.containsKey('strengthCardExerciseId'), isFalse);
      final read = await repository.watchSettings('u1').first;
      expect(read.strengthCardExerciseId, isNull);
    });

    test('anything but a name reads as automatic', () async {
      for (final value in <Object>[1, '', true]) {
        await user().set({
          'settings': {'strengthCardExerciseId': value},
        });
        final read = await repository.watchSettings('u1').first;
        expect(read.strengthCardExerciseId, isNull);
      }
    });
  });

  group('rest timer', () {
    test('is stored and read back', () async {
      final settings = defaults.copyWith(
        restTimer: const RestTimerSettings(
          enabled: false,
          defaultS: 120,
          notify: true,
          alert: RestAlert.vibrate,
        ),
      );

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['restTimer'], {
        'enabled': false,
        'defaultS': 120,
        'notify': true,
        'alert': 'vibrate',
      });
      expect(await repository.watchSettings('u1').first, settings);
    });

    test('missing or malformed values read as the defaults', () async {
      await user().set({
        'settings': {
          'restTimer': {
            'enabled': 'yes',
            'defaultS': 'long',
            'notify': 1,
            'alert': 'loud',
          },
        },
      });
      expect(
        (await repository.watchSettings('u1').first).restTimer,
        const RestTimerSettings(),
      );
      await user().set({
        'settings': {'restTimer': true},
      });
      expect(
        (await repository.watchSettings('u1').first).restTimer,
        const RestTimerSettings(),
      );
    });

    test('a duration outside the limits is clamped', () async {
      await user().set({
        'settings': {
          'restTimer': {'defaultS': 5000},
        },
      });
      expect(
        (await repository.watchSettings('u1').first).restTimer.defaultS,
        RestTimerSettings.maxS,
      );
      await user().set({
        'settings': {
          'restTimer': {'defaultS': 2.4},
        },
      });
      expect(
        (await repository.watchSettings('u1').first).restTimer.defaultS,
        RestTimerSettings.minS,
      );
    });
  });

  group('automatic warm-ups and tips', () {
    test(
      'the scheme, custom sets and scope are stored and read back',
      () async {
        final settings = defaults.copyWith(
          warmups: const WarmupSettings(
            scheme: WarmupScheme.custom,
            custom: [WarmupStep(45, 10), WarmupStep(70, 3)],
            scope: WarmupScope.firstPerMuscle,
          ),
        );

        await save(settings);

        final stored = (await user().get()).data()!['settings'] as Map;
        expect(stored['warmups'], {
          'scheme': 'custom',
          'custom': [
            {'percent': 45, 'reps': 10},
            {'percent': 70, 'reps': 3},
          ],
          'scope': 'firstPerMuscle',
        });
        // Older app versions read the switch.
        expect(stored['autoWarmups'], true);
        expect(await repository.watchSettings('u1').first, settings);
      },
    );

    test('off is written as the old switch off', () async {
      await save(
        defaults.copyWith(
          warmups: const WarmupSettings(scheme: WarmupScheme.off),
        ),
      );
      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['autoWarmups'], false);
    });

    test('a scheme picked before the stored one was seen counts', () async {
      await user().set({
        'settings': {
          'warmups': {'scheme': 'off'},
          'autoWarmups': false,
        },
      });
      await repository.saveSettings(
        'u1',
        defaults.copyWith(
          warmups: const WarmupSettings(scheme: WarmupScheme.full),
        ),
        from: defaults,
      );
      expect(
        (await repository.watchSettings('u1').first).warmups.scheme,
        WarmupScheme.full,
      );
    });

    test('the old switch reads as standard or off', () async {
      await user().set({
        'settings': {'autoWarmups': true},
      });
      expect(
        (await repository.watchSettings('u1').first).warmups,
        const WarmupSettings(),
      );
      await user().set({
        'settings': {'autoWarmups': false},
      });
      expect(
        (await repository.watchSettings('u1').first).warmups.scheme,
        WarmupScheme.off,
      );
    });

    test('the old switch written last by an older version wins', () async {
      await user().set({
        'settings': {
          'warmups': {'scheme': 'full', 'scope': 'every'},
          'autoWarmups': false,
        },
      });
      expect(
        (await repository.watchSettings('u1').first).warmups.scheme,
        WarmupScheme.off,
      );
      await user().set({
        'settings': {
          'warmups': {'scheme': 'off', 'scope': 'firstPerMuscle'},
          'autoWarmups': true,
        },
      });
      final warmups = (await repository.watchSettings('u1').first).warmups;
      expect(warmups.scheme, WarmupScheme.standard);
      expect(warmups.scope, WarmupScope.firstPerMuscle);
    });

    test('malformed custom sets are dropped or clamped', () async {
      await user().set({
        'settings': {
          'warmups': {
            'scheme': 'custom',
            'custom': [
              {'percent': 5, 'reps': 40},
              {'percent': 'half'},
              for (var i = 0; i < 6; i++) {'percent': 60, 'reps': 3},
            ],
            'scope': 'nearby',
          },
        },
      });
      final warmups = (await repository.watchSettings('u1').first).warmups;
      expect(warmups.custom.first, const WarmupStep(10, 20));
      expect(warmups.custom, hasLength(WarmupLimits.maxSets));
      expect(warmups.scope, WarmupScope.every);
    });

    test('custom without sets reads as standard', () async {
      await user().set({
        'settings': {
          'warmups': {'scheme': 'custom', 'custom': <Object?>[]},
        },
      });
      expect(
        (await repository.watchSettings('u1').first).warmups.scheme,
        WarmupScheme.standard,
      );
    });

    test('tips seen are added one by one, others kept', () async {
      await user().set({
        'settings': {
          'seenTips': ['later'],
        },
      });

      await repository.markTipSeen('u1', Tip.effort);
      await repository.markTipSeen('u1', Tip.setTypes);
      await repository.markTipSeen('u1', Tip.effort);
      await repository.markTipSeen('u1', Tip.muscleModel);
      // A whole save leaves them alone.
      await save(defaults);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['seenTips'], [
        'later',
        'effort',
        'setTypes',
        'muscleModel',
      ]);
      expect((await repository.watchSettings('u1').first).seenTips, {
        Tip.effort,
        Tip.setTypes,
        Tip.muscleModel,
      });
    });

    test('the onboarding paywall is kept as a tip; a retired one is '
        'ignored', () async {
      await repository.markTipSeen('u1', Tip.onboardingPaywall);
      await user().set({
        'settings': {
          'seenTips': FieldValue.arrayUnion(['firstWorkoutPaywall']),
        },
      }, SetOptions(merge: true));

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['seenTips'], ['onboardingPaywall', 'firstWorkoutPaywall']);
      expect((await repository.watchSettings('u1').first).seenTips, {
        Tip.onboardingPaywall,
      });
    });

    test('missing ones read as warm-ups on and no tip seen', () async {
      await user().set({
        'settings': {'weightUnit': 'kg'},
      });
      final settings = await repository.watchSettings('u1').first;
      expect(settings.warmups, const WarmupSettings());
      expect(settings.seenTips, isEmpty);
    });

    test('malformed ones read as the defaults, unknown tips dropped', () async {
      await user().set({
        'settings': {
          'autoWarmups': 'no',
          'seenTips': ['setTypes', 'later', 3],
        },
      });
      final settings = await repository.watchSettings('u1').first;
      expect(settings.warmups, const WarmupSettings());
      expect(settings.seenTips, {Tip.setTypes});
    });
  });

  group('step goal', () {
    test('is stored and read back', () async {
      final settings = defaults.copyWith(stepGoal: 7500);

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['stepGoal'], 7500);
      expect(await repository.watchSettings('u1').first, settings);
    });

    test('a missing or malformed goal reads as the default', () async {
      await user().set({
        'settings': {'stepGoal': 'many'},
      });
      expect(
        (await repository.watchSettings('u1').first).stepGoal,
        StepGoal.standard,
      );
    });

    test('a goal outside the limits is clamped and rounded', () async {
      await user().set({
        'settings': {'stepGoal': 999999},
      });
      expect(
        (await repository.watchSettings('u1').first).stepGoal,
        StepGoal.max,
      );
      await user().set({
        'settings': {'stepGoal': 12.0},
      });
      expect(
        (await repository.watchSettings('u1').first).stepGoal,
        StepGoal.min,
      );
      await user().set({
        'settings': {'stepGoal': 8000.4},
      });
      expect((await repository.watchSettings('u1').first).stepGoal, 8000);
    });
  });

  group('tracked measurements', () {
    test('are stored as codes and read back', () async {
      final settings = defaults.copyWith(
        customTrackedMeasurements: {
          BodyMeasurement.neck,
          BodyMeasurement.leftCalf,
        },
      );

      await save(settings);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['trackedMeasurements'], ['neck', 'leftCalf']);
      expect(await repository.watchSettings('u1').first, settings);
    });

    test('none tracked stays none', () async {
      final settings = defaults.copyWith(customTrackedMeasurements: {});

      await save(settings);

      expect(
        (await repository.watchSettings('u1').first).customTrackedMeasurements,
        isEmpty,
      );
    });

    test('not chosen is not stored', () async {
      await user().set({
        'settings': {
          'trackedMeasurements': ['neck'],
        },
      });

      await save(defaults);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored.containsKey('trackedMeasurements'), isFalse);
    });

    test('missing reads as not chosen, unknown codes are dropped', () async {
      await user().set({'settings': <String, Object?>{}});
      expect(
        (await repository.watchSettings('u1').first).customTrackedMeasurements,
        isNull,
      );
      await user().set({
        'settings': {
          'trackedMeasurements': ['waist', 'wingspan', 3],
        },
      });
      expect(
        (await repository.watchSettings('u1').first).customTrackedMeasurements,
        {BodyMeasurement.waist},
      );
    });
  });

  test('save keeps the other fields of the user document', () async {
    await user().set({
      'profile': {'goal': 'get_stronger'},
      'settings': {'reminderTimes': true, 'weightUnit': 'lb'},
    });

    await save(defaults.copyWith(weightUnit: WeightUnit.kg));

    expect((await user().get()).data(), {
      'profile': {'goal': 'get_stronger'},
      'settings': {'reminderTimes': true, 'weightUnit': 'kg'},
    });
  });

  test('save keeps the analytics consent forge_account writes', () async {
    await user().set({
      'settings': {'analyticsConsent': false},
    });
    await save(defaults.copyWith(stepGoal: 6000));
    expect((await user().get()).data()!['settings']['analyticsConsent'], false);
  });

  test('the stream emits every change', () async {
    final light = defaults.copyWith(themePreference: ThemePreference.light);
    final emitted = repository.watchSettings('u1');
    final expectation = expectLater(emitted, emitsInOrder([defaults, light]));

    await save(light);

    await expectation;
  });

  group('bar and plates', () {
    const plates = [
      Plate(weightKg: 20, pairs: 2),
      Plate(weightKg: 1.25, pairs: 1),
    ];
    final custom = defaults.copyWith(
      customBarWeightKg: 15,
      customEzBarWeightKg: 8,
      customTrapBarWeightKg: 30,
      customPlates: plates,
    );

    test('custom equipment is stored and read back', () async {
      await save(custom);

      final stored = (await user().get()).data()!['settings'] as Map;
      expect(stored['barWeightKg'], 15);
      expect(stored['ezBarWeightKg'], 8);
      expect(stored['trapBarWeightKg'], 30);
      expect(stored['plates'], [
        {'weightKg': 20, 'pairs': 2},
        {'weightKg': 1.25, 'pairs': 1},
      ]);
      expect(await repository.watchSettings('u1').first, custom);
    });

    test(
      'standard equipment is not stored, and clears custom equipment',
      () async {
        await save(custom);

        await save(custom.withStandardEquipment());

        final stored = (await user().get()).data()!['settings'] as Map;
        expect(stored.containsKey('barWeightKg'), isFalse);
        expect(stored.containsKey('ezBarWeightKg'), isFalse);
        expect(stored.containsKey('trapBarWeightKg'), isFalse);
        expect(stored.containsKey('plates'), isFalse);
        expect(
          await repository.watchSettings('u1').first,
          custom.withStandardEquipment(),
        );
      },
    );

    test('saving equipment keeps the other fields', () async {
      await user().set({
        'profile': {'goal': 'get_stronger'},
        'settings': {'reminderTimes': true, 'weightUnit': 'kg'},
      });

      await save(custom);

      final data = (await user().get()).data()!;
      expect(data['profile'], {'goal': 'get_stronger'});
      expect((data['settings'] as Map)['reminderTimes'], true);
      expect((data['settings'] as Map)['barWeightKg'], 15);
    });

    test('malformed equipment falls back or is skipped', () async {
      await user().set({
        'settings': {
          'barWeightKg': 'heavy',
          'ezBarWeightKg': null,
          'trapBarWeightKg': '30',
          'plates': [
            {'weightKg': 10, 'pairs': 2},
            {'weightKg': -5, 'pairs': 1},
            {'weightKg': 5, 'pairs': 1.5},
            'plate',
          ],
        },
      });

      final settings = await repository.watchSettings('u1').first;

      expect(settings.customBarWeightKg, isNull);
      expect(settings.customEzBarWeightKg, isNull);
      expect(settings.customTrapBarWeightKg, isNull);
      expect(
        settings.barWeightKg,
        UserSettings.defaultBarWeightKg(WeightUnit.lb),
      );
      expect(settings.plates, const [Plate(weightKg: 10, pairs: 2)]);
    });

    test('a bar weight of NaN is dropped, not clamped to the limit', () async {
      await user().set({
        'settings': {'barWeightKg': double.nan},
      });

      final settings = await repository.watchSettings('u1').first;

      expect(settings.customBarWeightKg, isNull);
      expect(
        settings.barWeightKg,
        UserSettings.defaultBarWeightKg(WeightUnit.lb),
      );
    });

    test('stored equipment beyond the limits is clamped', () async {
      await user().set({
        'settings': {
          'barWeightKg': 250,
          'ezBarWeightKg': -3,
          'trapBarWeightKg': 120,
          'plates': [
            {'weightKg': 0.05, 'pairs': 1},
            {'weightKg': 150, 'pairs': 30},
            {'weightKg': 10, 'pairs': -2},
            for (var i = 1; i <= 12; i++) {'weightKg': 20 + i, 'pairs': 1},
          ],
        },
      });

      final settings = await repository.watchSettings('u1').first;

      expect(settings.barWeightKg, maxBarWeightKg);
      expect(settings.ezBarWeightKg, 0);
      expect(settings.trapBarWeightKg, maxBarWeightKg);
      expect(settings.plates, hasLength(maxPlateSizes));
      expect(
        settings.plates.first,
        const Plate(weightKg: maxPlateWeightKg, pairs: maxPlatePairs),
      );
      // The 12 largest win; 21 kg, 10 kg and the clamped 0.1 kg are dropped.
      expect(settings.plates.last, const Plate(weightKg: 22, pairs: 1));
    });
  });
}
