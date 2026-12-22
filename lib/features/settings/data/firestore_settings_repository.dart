import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_firebase/forge_firebase.dart';

import '../../../core/user_document.dart';
import '../../body/domain/body_entry.dart';
import '../../programs/domain/calendar_date.dart';
import '../domain/settings_repository.dart';
import '../domain/user_settings.dart';

/// Settings live in the `settings` map of `users/{uid}`, a document shared
/// with other features, so writes always merge and name only what changed.
/// `FirestoreCollection` only offers whole-document writes, hence the direct
/// Firestore access.
class FirestoreSettingsRepository implements SettingsRepository {
  const FirestoreSettingsRepository(
    this._firestore, {
    required this.defaults,
    required this.isGuest,
    required this.deletionUnderway,
  });

  final FirebaseFirestore _firestore;

  /// See [watchUserDocument].
  final bool Function(String uid) isGuest;
  final ValueListenable<bool> deletionUnderway;

  /// Used for whatever the document does not store (yet).
  final UserSettings defaults;

  static const _weightCodes = {WeightUnit.kg: 'kg', WeightUnit.lb: 'lb'};
  static const _lengthCodes = {LengthUnit.cm: 'cm', LengthUnit.inch: 'in'};
  static const _themeCodes = {
    ThemePreference.system: 'system',
    ThemePreference.light: 'light',
    ThemePreference.dark: 'dark',
  };
  static const _effortCodes = {
    EffortScale.byFeel: 'feel',
    EffortScale.rir: 'rir',
    EffortScale.rpe: 'rpe',
  };

  /// [ProgressionMode.suggest] is stored as no value.
  static const _progressionCodes = {
    ProgressionMode.off: 'off',
    ProgressionMode.autofill: 'autofill',
  };

  /// [WeekStart.automatic] is stored as no value.
  static const _weekStartCodes = {
    WeekStart.monday: 'monday',
    WeekStart.sunday: 'sunday',
    WeekStart.saturday: 'saturday',
  };

  /// [AppLanguage.automatic] is stored as no value.
  static final _languageCodes = {
    for (final language in AppLanguage.values) language: ?language.code,
  };
  static const _alertCodes = {
    RestAlert.chimeVibrate: 'chimeVibrate',
    RestAlert.chime: 'chime',
    RestAlert.vibrate: 'vibrate',
    RestAlert.off: 'off',
  };
  static const _schemeCodes = {
    WarmupScheme.off: 'off',
    WarmupScheme.light: 'light',
    WarmupScheme.standard: 'standard',
    WarmupScheme.full: 'full',
    WarmupScheme.custom: 'custom',
  };
  static const _scopeCodes = {
    WarmupScope.every: 'every',
    WarmupScope.firstPerMuscle: 'firstPerMuscle',
  };
  static const _tipCodes = {
    Tip.effort: 'effort',
    Tip.setTypes: 'setTypes',
    Tip.autoWarmups: 'autoWarmups',
    Tip.muscleModel: 'muscleModel',
    Tip.onboardingPaywall: 'onboardingPaywall',
    Tip.modelTurn: 'modelTurn',
    Tip.volumeModel: 'volumeModel',
    Tip.trainingDays: 'trainingDays',
    Tip.ruler: 'ruler',
  };

  @override
  Stream<UserSettings> watchSettings(String uid) => watchUserDocument(
    _firestore,
    uid,
    isGuest: isGuest,
    deletionUnderway: deletionUnderway,
    logTag: 'settings',
  ).map((user) => _fromMap(user['settings'], user['progressionSteps']));

  @override
  Future<Result<void>> saveSettings(
    String uid,
    UserSettings settings, {
    required UserSettings from,
  }) => guard(() async {
    final changes = _changes(_toMap(from), _toMap(settings));
    // What app versions before the schemes read. It outweighs the scheme
    // (see [_warmups]), so the two are always written together.
    if (changes['warmups'] case {'scheme': _}) {
      changes['autoWarmups'] = settings.warmups.scheme != WarmupScheme.off;
    }
    // Picking a scale turns the question on: a stored "off" must not outlive
    // it.
    if (changes.containsKey('effortScale')) {
      changes['askEffort'] = settings.askEffort;
    }
    if (changes.isEmpty) return;
    await _user(uid).set({'settings': changes}, SetOptions(merge: true));
  }, mapper: mapFirebaseError);

  /// The leaves of [to] that differ from [from]'s, those [to] lacks as
  /// deletions; a list is one leaf.
  static Map<String, Object?> _changes(
    Map<String, Object?> from,
    Map<String, Object?> to,
  ) {
    final changes = <String, Object?>{};
    for (final key in {...from.keys, ...to.keys}) {
      final value = to[key];
      if (value is Map<String, Object?>) {
        final nested = _changes(
          from[key] as Map<String, Object?>? ?? const {},
          value,
        );
        if (nested.isNotEmpty) changes[key] = nested;
      } else if (!const DeepCollectionEquality().equals(from[key], value)) {
        changes[key] = value ?? FieldValue.delete();
      }
    }
    return changes;
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _firestore.collection('users').doc(uid);

  UserSettings _fromMap(Object? raw, Object? steps) {
    final map = raw is Map ? raw : const <String, Object?>{};
    return UserSettings(
      weightUnit: _decode(_weightCodes, map['weightUnit'], defaults.weightUnit),
      lengthUnit: _decode(_lengthCodes, map['lengthUnit'], defaults.lengthUnit),
      themePreference: _decode(
        _themeCodes,
        map['themeMode'],
        defaults.themePreference,
      ),
      // "Off" was an older choice, replaced by by feel.
      effortScale: map['effortScale'] == 'off'
          ? EffortScale.byFeel
          : _decode(_effortCodes, map['effortScale'], defaults.effortScale),
      askEffort: switch (map['askEffort']) {
        final bool ask => ask,
        _ => defaults.askEffort,
      },
      progression: switch (map['progression']) {
        'off' => ProgressionMode.off,
        'autofill' => ProgressionMode.autofill,
        _ => ProgressionMode.suggest,
      },
      progressionSteps: _steps(steps),
      weekStart: _decode(_weekStartCodes, map['weekStart'], defaults.weekStart),
      language: _decode(_languageCodes, map['language'], defaults.language),
      restTimer: _restTimer(map['restTimer']),
      keepScreenOn: switch (map['keepScreenOn']) {
        final bool on => on,
        _ => defaults.keepScreenOn,
      },
      platesInWorkout: map['platesInWorkout'] != false,
      platesCollapsed: map['platesCollapsed'] == true,
      warmups: _warmups(map['warmups'], map['autoWarmups']),
      seenTips: _tips(map['seenTips']),
      stepGoal: _stepGoal(map['stepGoal']),
      muscleHintPlays: _count(map['muscleHintPlays']),
      workoutReminder: _workoutReminder(map['reminders']),
      measurementReminder: _measurementReminder(map['reminders']),
      customBarWeightKg: _barWeight(map['barWeightKg']),
      customEzBarWeightKg: _barWeight(map['ezBarWeightKg']),
      customTrapBarWeightKg: _barWeight(map['trapBarWeightKg']),
      customPlates: _plates(map['plates']),
      customTrackedMeasurements: _measurements(map['trackedMeasurements']),
      strengthCardExerciseId: switch (map['strengthCardExerciseId']) {
        final String id when id.isNotEmpty => id,
        _ => null,
      },
    );
  }

  @override
  Future<Result<void>> saveProgressionStep(
    String uid,
    String exerciseId,
    double? kg,
  ) => guard(
    () => _user(uid).set({
      'progressionSteps': {exerciseId: kg ?? FieldValue.delete()},
    }, SetOptions(merge: true)),
    mapper: mapFirebaseError,
  );

  /// Entries that are not a positive finite number are dropped.
  static Map<String, double> _steps(Object? raw) => raw is Map
      ? {
          for (final MapEntry(:key, :value) in raw.entries)
            if (key is String && value is num && value.isFinite && value > 0)
              key: value.toDouble(),
        }
      : const {};

  @override
  Future<Result<void>> markTipSeen(String uid, Tip tip) => guard(
    () => _user(uid).set({
      'settings': {
        'seenTips': FieldValue.arrayUnion([_tipCodes[tip]]),
      },
    }, SetOptions(merge: true)),
    mapper: mapFirebaseError,
  );

  /// The progression mode, week start, language, the plates switch and
  /// fold, bars, plates, tracked measurements and the Strength card's
  /// exercise are there only while chosen or customised: without them they
  /// read as the default. Seen tips are only ever added, by [markTipSeen].
  static Map<String, Object?> _toMap(UserSettings settings) => {
    'weightUnit': _weightCodes[settings.weightUnit],
    'lengthUnit': _lengthCodes[settings.lengthUnit],
    'themeMode': _themeCodes[settings.themePreference],
    'effortScale': _effortCodes[settings.effortScale],
    'askEffort': settings.askEffort,
    'progression': ?_progressionCodes[settings.progression],
    'weekStart': ?_weekStartCodes[settings.weekStart],
    'language': ?_languageCodes[settings.language],
    'restTimer': {
      'enabled': settings.restTimer.enabled,
      'defaultS': settings.restTimer.defaultS,
      'notify': ?settings.restTimer.notify,
      'alert': _alertCodes[settings.restTimer.alert],
    },
    'keepScreenOn': settings.keepScreenOn,
    if (!settings.platesInWorkout) 'platesInWorkout': false,
    if (settings.platesCollapsed) 'platesCollapsed': true,
    'warmups': {
      'scheme': _schemeCodes[settings.warmups.scheme],
      'custom': [
        for (final step in settings.warmups.custom)
          {'percent': step.percent, 'reps': step.reps},
      ],
      'scope': _scopeCodes[settings.warmups.scope],
    },
    'stepGoal': settings.stepGoal,
    'muscleHintPlays': settings.muscleHintPlays,
    'reminders': {
      'workout': {
        'enabled': settings.workoutReminder.enabled,
        'minute': settings.workoutReminder.minute,
      },
      'measurement': {
        'enabled': settings.measurementReminder.enabled,
        'everyWeeks': settings.measurementReminder.everyWeeks,
        'from': ?settings.measurementReminder.from?.toIso(),
        'minute': settings.measurementReminder.minute,
      },
    },
    'barWeightKg': ?settings.customBarWeightKg,
    'ezBarWeightKg': ?settings.customEzBarWeightKg,
    'trapBarWeightKg': ?settings.customTrapBarWeightKg,
    'plates': ?settings.customPlates
        ?.map((plate) => {'weightKg': plate.weightKg, 'pairs': plate.pairs})
        .toList(),
    'trackedMeasurements': ?settings.customTrackedMeasurements
        ?.map((measurement) => measurement.code)
        .toList(),
    'strengthCardExerciseId': ?settings.strengthCardExerciseId,
  };

  /// Unknown codes are dropped; anything but a list reads as not chosen.
  static Set<BodyMeasurement>? _measurements(Object? raw) => raw is List
      ? {for (final code in raw) ?BodyMeasurement.fromCode(code)}
      : null;

  /// The warm-up settings; without them (written before schemes), the old
  /// switch [legacy]: off reads as off, on or missing as the defaults.
  /// Malformed custom sets are dropped and values clamped; a custom scheme
  /// left without sets reads as standard.
  WarmupSettings _warmups(Object? raw, Object? legacy) {
    final fallback = defaults.warmups;
    if (raw is! Map) {
      return legacy == false
          ? fallback.copyWith(scheme: WarmupScheme.off)
          : fallback;
    }
    final custom = [
      if (raw['custom'] case final List<Object?> entries)
        for (final entry in entries)
          if (entry case {'percent': final num percent, 'reps': final num reps}
              when percent.isFinite && reps.isFinite)
            WarmupStep(
              percent.round().clamp(
                WarmupLimits.minPercent,
                WarmupLimits.maxPercent,
              ),
              reps.round().clamp(WarmupLimits.minReps, WarmupLimits.maxReps),
            ),
    ].take(WarmupLimits.maxSets).toList();
    var scheme = _decode(_schemeCodes, raw['scheme'], fallback.scheme);
    if (scheme == WarmupScheme.custom && custom.isEmpty) {
      scheme = WarmupScheme.standard;
    }
    // This app writes both in agreement: a mismatch is an older version
    // flipping the switch last, which wins.
    if (legacy == false) scheme = WarmupScheme.off;
    if (legacy == true && scheme == WarmupScheme.off) {
      scheme = WarmupScheme.standard;
    }
    return WarmupSettings(
      scheme: scheme,
      custom: custom,
      scope: _decode(_scopeCodes, raw['scope'], fallback.scope),
    );
  }

  /// Unknown codes are dropped; anything but a list reads as none seen.
  static Set<Tip> _tips(Object? raw) => raw is List
      ? {
          for (final MapEntry(:key, :value) in _tipCodes.entries)
            if (raw.contains(value)) key,
        }
      : const {};

  /// Anything missing or of the wrong type reads as the default; the
  /// duration is clamped to the limits.
  RestTimerSettings _restTimer(Object? raw) {
    final fallback = defaults.restTimer;
    if (raw is! Map) return fallback;
    final enabled = raw['enabled'];
    final seconds = raw['defaultS'];
    final notify = raw['notify'];
    return RestTimerSettings(
      enabled: enabled is bool ? enabled : fallback.enabled,
      defaultS: seconds is num && seconds.isFinite
          ? seconds.round().clamp(
              RestTimerSettings.minS,
              RestTimerSettings.maxS,
            )
          : fallback.defaultS,
      notify: notify is bool ? notify : fallback.notify,
      alert: _decode(_alertCodes, raw['alert'], fallback.alert),
    );
  }

  int _count(Object? raw) =>
      raw is num && raw.isFinite ? raw.round().clamp(0, 99) : 0;

  /// Anything but a number reads as the default; a number is rounded and
  /// clamped to the limits.
  int _stepGoal(Object? raw) => raw is num && raw.isFinite
      ? raw.round().clamp(StepGoal.min, StepGoal.max)
      : defaults.stepGoal;

  /// Anything missing or of the wrong type reads as the default.
  WorkoutReminderSettings _workoutReminder(Object? reminders) {
    final fallback = defaults.workoutReminder;
    final raw = reminders is Map ? reminders['workout'] : null;
    if (raw is! Map) return fallback;
    final enabled = raw['enabled'];
    return WorkoutReminderSettings(
      enabled: enabled is bool ? enabled : fallback.enabled,
      minute: _minute(raw['minute']) ?? fallback.minute,
    );
  }

  /// Anything missing or of the wrong type reads as the default; a cadence
  /// the app does not offer reads as the nearest longer one.
  MeasurementReminderSettings _measurementReminder(Object? reminders) {
    final fallback = defaults.measurementReminder;
    final raw = reminders is Map ? reminders['measurement'] : null;
    if (raw is! Map) return fallback;
    final enabled = raw['enabled'];
    final weeks = raw['everyWeeks'];
    return MeasurementReminderSettings(
      enabled: enabled is bool ? enabled : fallback.enabled,
      everyWeeks: weeks is num && weeks.isFinite
          ? MeasurementReminderSettings.choicesWeeks.firstWhere(
              (choice) => choice >= weeks,
              orElse: () => MeasurementReminderSettings.choicesWeeks.last,
            )
          : fallback.everyWeeks,
      from: CalendarDate.tryParse(raw['from']) ?? fallback.from,
      minute: _minute(raw['minute']) ?? fallback.minute,
    );
  }

  static int? _minute(Object? raw) => raw is num && raw.isFinite
      ? raw.round().clamp(0, ReminderTime.max)
      : null;

  // NaN clamps to the upper limit rather than staying NaN, so it is dropped
  // here instead, as any other malformed value is.
  static double? _barWeight(Object? raw) => raw is num && raw.isFinite
      ? raw.toDouble().clamp(0, maxBarWeightKg)
      : null;

  /// Malformed entries are dropped and values outside the limits clamped,
  /// rather than failing the whole settings.
  static List<Plate>? _plates(Object? raw) {
    if (raw is! List) return null;
    final plates = [
      for (final entry in raw)
        if (entry case {'weightKg': final num weight, 'pairs': final int pairs}
            when weight > 0)
          Plate(
            weightKg: weight.toDouble().clamp(
              minPlateWeightKg,
              maxPlateWeightKg,
            ),
            pairs: pairs.clamp(0, maxPlatePairs),
          ),
    ]..sort((a, b) => b.weightKg.compareTo(a.weightKg));
    return plates.take(maxPlateSizes).toList();
  }

  /// Unknown or missing codes fall back, so a newer app version's values never
  /// break an older one.
  static T _decode<T>(Map<T, String> codes, Object? code, T fallback) {
    for (final MapEntry(:key, :value) in codes.entries) {
      if (value == code) return key;
    }
    return fallback;
  }
}
