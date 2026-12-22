import 'package:forge_core/forge_core.dart';

import '../../body/domain/body_entry.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../programs/domain/calendar_date.dart';

enum WeightUnit { kg, lb }

enum LengthUnit { cm, inch }

enum ThemePreference { system, light, dark }

/// How a set's effort is shown and picked. Always stored as reps in reserve
/// (RIR) whichever is shown; see `EffortScaleSteps`.
enum EffortScale { byFeel, rir, rpe }

/// What the workout does with today's progression target (Premium): nothing
/// beyond last time's values, offer it on the exercise card, or fill it in.
enum ProgressionMode { off, suggest, autofill }

/// The first day of the week everywhere in the app (`settings.weekStart`).
enum WeekStart {
  /// The phone's, from its region (which may give Friday too).
  automatic,
  monday,
  sunday,
  saturday;

  /// The first day of the week as an ISO weekday (1 Monday to 7 Sunday);
  /// [phoneFirstWeekday] when [automatic].
  int firstWeekday(int phoneFirstWeekday) => switch (this) {
    automatic => phoneFirstWeekday,
    monday => DateTime.monday,
    sunday => DateTime.sunday,
    saturday => DateTime.saturday,
  };
}

/// The app's language (`settings.language`).
enum AppLanguage {
  /// The phone's, when the app has it; else English.
  automatic(null),
  english('en'),
  turkish('tr'),
  spanish('es'),
  german('de'),
  french('fr'),
  portuguese('pt'),
  italian('it'),
  japanese('ja'),
  korean('ko'),
  chineseTraditional('zh-Hant'),
  polish('pl'),
  dutch('nl'),
  arabic('ar'),
  hebrew('he'),
  indonesian('id'),
  vietnamese('vi'),
  thai('th'),
  swedish('sv'),
  danish('da'),
  norwegian('nb'),
  czech('cs'),
  romanian('ro'),
  ukrainian('uk'),
  hungarian('hu'),
  chineseSimplified('zh-Hans'),
  russian('ru'),
  catalan('ca'),
  croatian('hr'),
  slovak('sk'),
  greek('el'),
  finnish('fi'),
  hindi('hi'),
  malay('ms');

  const AppLanguage(this.code);

  /// The app's code of the language (`settings.language`, content's
  /// `l10n.<code>`): ISO 639-1, but Chinese is `zh-Hans` or `zh-Hant` by
  /// script; null when [automatic].
  final String? code;
}

/// The first day of the week in region [countryCode] (ISO 3166, e.g.
/// `TR`) as an ISO weekday: Monday unless CLDR lists another.
int regionFirstWeekday(String countryCode) {
  final region = countryCode.toUpperCase();
  if (_sundayRegions.contains(region)) return DateTime.sunday;
  if (_saturdayRegions.contains(region)) return DateTime.saturday;
  if (_fridayRegions.contains(region)) return DateTime.friday;
  return DateTime.monday;
}

// CLDR 49 supplemental weekData firstDay ("001", the default, is Monday).
const _sundayRegions = {
  'AG', 'AS', 'BD', 'BR', 'BS', 'BT', 'BW', 'BZ', 'CA', 'CO', 'DM', 'DO', //
  'ET', 'GT', 'GU', 'HK', 'HN', 'ID', 'IL', 'IN', 'IS', 'JM', 'JP', 'KE', //
  'KH', 'KR', 'LA', 'MH', 'MM', 'MO', 'MT', 'MX', 'MZ', 'NI', 'NP', 'PA', //
  'PE', 'PH', 'PK', 'PR', 'PT', 'PY', 'SA', 'SG', 'SV', 'TH', 'TT', 'TW', //
  'UM', 'US', 'VE', 'VI', 'WS', 'YE', 'ZA', 'ZW', //
};
const _saturdayRegions = {
  'AF', 'BH', 'DJ', 'DZ', 'EG', 'IQ', 'IR', 'JO', 'KW', 'LY', 'OM', 'QA', //
  'SD', 'SY', //
};
const _fridayRegions = {'MV'};

/// How often the Exercises tab sweeps its body model as a hint
/// (`settings.muscleHintPlays`).
const muscleHintLimit = 3;

/// A first-use tip, or a paywall moment, the app shows once
/// (`settings.seenTips`).
enum Tip {
  /// After the first set is ticked: effort can be logged.
  effort,

  /// In the add-set sheet: what the set types are.
  setTypes,

  /// Once a workout has automatic warm-ups: they can be turned off.
  autoWarmups,

  /// Under the Exercises tab's body model: tapping or sliding opens a
  /// muscle's exercises.
  muscleModel,

  /// The paywall at the end of onboarding.
  onboardingPaywall,

  /// On a turnable 3D model (the exercise page's stage): drag to turn,
  /// pinch to zoom.
  modelTurn,

  /// On Weekly volume's body model: drag to turn, tap a muscle.
  volumeModel,

  /// In the Training days sheet: how weekdays are picked.
  trainingDays,

  /// Under a ruler answer: drag it, or tap the number to type.
  ruler,
}

const kgPerLb = 0.45359237;
const cmPerInch = 2.54;

extension WeightUnitConversion on WeightUnit {
  double toKg(double value) => switch (this) {
    WeightUnit.kg => value,
    WeightUnit.lb => value * kgPerLb,
  };

  double fromKg(double kg) => switch (this) {
    WeightUnit.kg => kg,
    WeightUnit.lb => kg / kgPerLb,
  };

  /// A lifted weight stored as [kg], as the user sees it in this unit: see
  /// [shown].
  double shownFromKg(double kg) => shown(fromKg(kg));

  /// What lifted weights go up and down by in this unit: 2.5 kg or 5 lb.
  double get weightStep => switch (this) {
    WeightUnit.kg => 2.5,
    WeightUnit.lb => 5,
  };

  /// A lifted weight in this unit as the user sees it. Within two decimals
  /// (the precision weight fields show) it was typed in this unit and shows
  /// as typed; otherwise it was typed in the other unit and shows rounded,
  /// to whole lb or to half kg, or to two decimals when that rounding would
  /// show a weight as 0. Only for display: fields store what is typed,
  /// converted to kg.
  double shown(double value) {
    final hundredths = value * 100;
    final grid = hundredths.round() / 100;
    // A kg round trip drifts at most 3e-11 hundredths up to 1000 kg; the
    // nearest a two-decimal weight in the other unit comes is 4e-6
    // (538.92 lb, 244.45 kg).
    if ((hundredths - hundredths.round()).abs() < 1e-8) return grid;
    return _rounded(value);
  }

  /// An estimated one-rep max stored as [kg], as the user sees it: computed,
  /// never typed, so always rounded as [shown] rounds.
  double estimatedFromKg(double kg) => _rounded(fromKg(kg));

  /// Whole lb or half kg; two decimals when that would show a weight as 0.
  double _rounded(double value) {
    final rounded = switch (this) {
      WeightUnit.kg => (value * 2).round() / 2,
      WeightUnit.lb => value.roundToDouble(),
    };
    if (rounded != 0 || value <= 0) return rounded;
    final hundredths = (value * 100).round() / 100;
    return hundredths > 0 ? hundredths : 0.01;
  }
}

extension LengthUnitConversion on LengthUnit {
  double toCm(double value) => switch (this) {
    LengthUnit.cm => value,
    LengthUnit.inch => value * cmPerInch,
  };

  double fromCm(double cm) => switch (this) {
    LengthUnit.cm => cm,
    LengthUnit.inch => cm / cmPerInch,
  };
}

/// Limits of the bar and plate inventory. They keep the plate calculator's
/// search bounded and let 0.25 lb (0.113 kg) change plates in.
const maxBarWeightKg = 100.0;
const minPlateWeightKg = 0.1;
const maxPlateWeightKg = 100.0;
const maxPlateSizes = 12;
const maxPlatePairs = 20;

/// One plate size the user can load, and how many pairs of it they have.
class Plate extends Equatable {
  const Plate({required this.weightKg, required this.pairs});

  final double weightKg;
  final int pairs;

  @override
  List<Object?> get props => [weightKg, pairs];
}

/// How the end of a rest is signalled.
enum RestAlert {
  chimeVibrate,
  chime,
  vibrate,
  off;

  bool get chimes => this == chimeVibrate || this == chime;

  bool get vibrates => this == chimeVibrate || this == vibrate;
}

/// The rest timer (`settings.restTimer`).
class RestTimerSettings extends Equatable {
  const RestTimerSettings({
    this.enabled = true,
    this.defaultS = 90,
    this.notify,
    this.alert = RestAlert.chimeVibrate,
  });

  /// Whether ticking a set starts a rest.
  final bool enabled;

  /// The rest when neither the program nor the exercise gives one.
  final int defaultS;

  /// Whether a notification says when a rest is over while the app is in
  /// the background; null until the user has been asked.
  final bool? notify;

  /// The sound and vibration when a rest is over.
  final RestAlert alert;

  static const minS = 15;
  static const maxS = 600;

  /// What the settings page offers for [defaultS].
  static const choicesS = [30, 45, 60, 90, 120, 150, 180, 240, 300];

  RestTimerSettings copyWith({
    bool? enabled,
    int? defaultS,
    bool? notify,
    RestAlert? alert,
  }) => RestTimerSettings(
    enabled: enabled ?? this.enabled,
    defaultS: defaultS ?? this.defaultS,
    notify: notify ?? this.notify,
    alert: alert ?? this.alert,
  );

  @override
  List<Object?> get props => [enabled, defaultS, notify, alert];
}

/// One automatic warm-up set: [percent] of the first working set's weight
/// for [reps].
class WarmupStep extends Equatable {
  const WarmupStep(this.percent, this.reps);

  final int percent;
  final int reps;

  @override
  List<Object?> get props => [percent, reps];
}

/// Limits of a custom warm-up scheme.
abstract final class WarmupLimits {
  static const maxSets = 5;
  static const minPercent = 10;
  static const maxPercent = 95;
  static const minReps = 1;
  static const maxReps = 20;
}

/// Which warm-up sets exercises start with (`settings.warmups.scheme`).
enum WarmupScheme {
  off([]),
  light([WarmupStep(60, 6)]),
  standard([WarmupStep(50, 8), WarmupStep(75, 4)]),
  full([WarmupStep(40, 8), WarmupStep(60, 5), WarmupStep(80, 2)]),

  /// [WarmupSettings.custom].
  custom([]);

  const WarmupScheme(this.presetSteps);

  /// A preset's sets; none for [off] and [custom].
  final List<WarmupStep> presetSteps;
}

/// Which exercises get warm-ups (`settings.warmups.scope`).
enum WarmupScope {
  every,

  /// Only an exercise whose main muscle no earlier exercise of the workout
  /// has.
  firstPerMuscle,
}

/// The automatic warm-up sets (`settings.warmups`).
class WarmupSettings extends Equatable {
  const WarmupSettings({
    this.scheme = WarmupScheme.standard,
    this.custom = const [],
    this.scope = WarmupScope.every,
  });

  final WarmupScheme scheme;

  /// The custom sets in the order entered, 1 to [WarmupLimits.maxSets],
  /// each within [WarmupLimits]; kept while another scheme is chosen.
  final List<WarmupStep> custom;
  final WarmupScope scope;

  /// The sets added to an exercise; none when off.
  List<WarmupStep> get steps =>
      scheme == WarmupScheme.custom ? custom : scheme.presetSteps;

  /// The sets warm-ups follow by position for their suggestions; off,
  /// warm-ups added by hand follow the standard ones.
  List<WarmupStep> get rampSteps =>
      steps.isEmpty ? WarmupScheme.standard.presetSteps : steps;

  /// Custom, starting from the current sets when there is no custom yet.
  WarmupSettings toCustom() => WarmupSettings(
    scheme: WarmupScheme.custom,
    custom: custom.isEmpty ? rampSteps : custom,
    scope: scope,
  );

  WarmupSettings copyWith({
    WarmupScheme? scheme,
    List<WarmupStep>? custom,
    WarmupScope? scope,
  }) => WarmupSettings(
    scheme: scheme ?? this.scheme,
    custom: custom ?? this.custom,
    scope: scope ?? this.scope,
  );

  @override
  List<Object?> get props => [scheme, custom, scope];
}

/// The set "Add warm-up set" appends after [steps]: midway from the last
/// one to 90 % (on 5 %), half its reps; 50 % × 8 for the first.
WarmupStep nextWarmupStep(List<WarmupStep> steps) {
  final last = steps.lastOrNull;
  if (last == null) return const WarmupStep(50, 8);
  final percent = (((last.percent + 90) / 2) / 5).round() * 5;
  return WarmupStep(
    percent.clamp(WarmupLimits.minPercent, WarmupLimits.maxPercent),
    (last.reps ~/ 2).clamp(WarmupLimits.minReps, WarmupLimits.maxReps),
  );
}

/// A local time of day, in minutes after midnight, for reminders.
abstract final class ReminderTime {
  static const max = 24 * 60 - 1;
}

/// The reminder on the active program's training days
/// (`settings.reminders.workout`).
class WorkoutReminderSettings extends Equatable {
  const WorkoutReminderSettings({this.enabled = false, this.minute = 8 * 60});

  final bool enabled;

  /// Minutes after local midnight, 0 to [ReminderTime.max].
  final int minute;

  WorkoutReminderSettings copyWith({bool? enabled, int? minute}) =>
      WorkoutReminderSettings(
        enabled: enabled ?? this.enabled,
        minute: minute ?? this.minute,
      );

  @override
  List<Object?> get props => [enabled, minute];
}

/// The reminder to log weight and measurements
/// (`settings.reminders.measurement`): every [everyWeeks] weeks from
/// [from], which also gives its weekday.
class MeasurementReminderSettings extends Equatable {
  const MeasurementReminderSettings({
    this.enabled = false,
    this.everyWeeks = 4,
    this.from,
    this.minute = 9 * 60,
  });

  final bool enabled;
  final int everyWeeks;

  /// The first date of the series; null until the reminder is turned on.
  final CalendarDate? from;

  /// Minutes after local midnight, 0 to [ReminderTime.max].
  final int minute;

  /// What the settings offer for [everyWeeks].
  static const choicesWeeks = [1, 2, 4];

  MeasurementReminderSettings copyWith({
    bool? enabled,
    int? everyWeeks,
    CalendarDate? from,
    int? minute,
  }) => MeasurementReminderSettings(
    enabled: enabled ?? this.enabled,
    everyWeeks: everyWeeks ?? this.everyWeeks,
    from: from ?? this.from,
    minute: minute ?? this.minute,
  );

  @override
  List<Object?> get props => [enabled, everyWeeks, from, minute];
}

/// The daily step goal (`settings.stepGoal`) the user can choose.
abstract final class StepGoal {
  static const standard = 10000;
  static const min = 1000;
  static const max = 50000;

  /// The editor's minus and plus move in these steps.
  static const step = 100;

  /// [goal] moved [steps] steps up (or down when negative), kept within
  /// the limits.
  static int stepped(int goal, int steps) =>
      (goal + steps * step).clamp(min, max);

  /// A typed goal on the nearest step, or null outside the limits.
  static int? typed(int value) => value < min || value > max
      ? null
      : ((value / step).round() * step).clamp(min, max);
}

/// The user's app preferences. Values are always stored metric; these only
/// choose how they are shown.
class UserSettings extends Equatable {
  const UserSettings({
    required this.weightUnit,
    required this.lengthUnit,
    this.themePreference = ThemePreference.system,
    this.effortScale = EffortScale.byFeel,
    this.askEffort = true,
    this.progression = ProgressionMode.suggest,
    this.progressionSteps = const {},
    this.weekStart = WeekStart.automatic,
    this.language = AppLanguage.automatic,
    this.restTimer = const RestTimerSettings(),
    this.keepScreenOn = true,
    this.platesInWorkout = true,
    this.platesCollapsed = false,
    this.warmups = const WarmupSettings(),
    this.seenTips = const {},
    this.stepGoal = StepGoal.standard,
    this.muscleHintPlays = 0,
    this.workoutReminder = const WorkoutReminderSettings(),
    this.measurementReminder = const MeasurementReminderSettings(),
    this.customBarWeightKg,
    this.customEzBarWeightKg,
    this.customTrapBarWeightKg,
    this.customPlates,
    this.customTrackedMeasurements,
    this.strengthCardExerciseId,
  });

  /// Imperial for the countries that use it day to day, metric elsewhere.
  factory UserSettings.defaultsFor(String? countryCode) {
    final imperial = _imperialCountries.contains(countryCode?.toUpperCase());
    return UserSettings(
      weightUnit: imperial ? WeightUnit.lb : WeightUnit.kg,
      lengthUnit: imperial ? LengthUnit.inch : LengthUnit.cm,
    );
  }

  static const _imperialCountries = {'US', 'LR', 'MM'};

  final WeightUnit weightUnit;
  final LengthUnit lengthUnit;
  final ThemePreference themePreference;
  final EffortScale effortScale;

  /// Whether ticking a working set asks its effort; off, efforts are still
  /// shown and picked in [effortScale].
  final bool askEffort;

  /// `settings.progression`; absent reads as [ProgressionMode.suggest].
  final ProgressionMode progression;

  /// The weight step in kg the user picked per exercise id for its
  /// progression. Kept as `progressionSteps` on the user document beside
  /// `settings`, so [UpdateSettings] never writes it (see
  /// `SaveProgressionStep`).
  final Map<String, double> progressionSteps;
  final WeekStart weekStart;
  final AppLanguage language;
  final RestTimerSettings restTimer;

  /// Whether the screen stays awake while a workout is in progress.
  final bool keepScreenOn;

  /// Whether the set panel shows the bar's plates under the weight of a
  /// barbell exercise (the strip, or its free placeholder).
  final bool platesInWorkout;

  /// Whether that strip is folded to its "Plates" row.
  final bool platesCollapsed;

  /// Which warm-up sets exercises logged with a weight and reps start with
  /// in a workout in progress, and which exercises; see `warmedUp`.
  final WarmupSettings warmups;

  /// The first-use tips dismissed, or no longer needed as the user did
  /// what they tell.
  final Set<Tip> seenTips;

  /// Steps a day, within [StepGoal.min] and [StepGoal.max].
  final int stepGoal;

  /// How often the Exercises tab has swept its body model to show that a
  /// muscle can be tapped; it stops after [muscleHintLimit].
  final int muscleHintPlays;

  final WorkoutReminderSettings workoutReminder;
  final MeasurementReminderSettings measurementReminder;

  /// Set once the user edits their bar; until then [barWeightKg] follows
  /// [weightUnit], so switching units also switches the standard bar.
  final double? customBarWeightKg;

  /// Like [customBarWeightKg], for the EZ bar and the trap bar.
  final double? customEzBarWeightKg;
  final double? customTrapBarWeightKg;

  /// Set once the user edits their plates; see [customBarWeightKg].
  final List<Plate>? customPlates;

  /// What a measurement day asks for, once the user has chosen; until
  /// then a default that depends on the profile's sex.
  final Set<BodyMeasurement>? customTrackedMeasurements;

  /// The exercise the Progress tab's Strength card shows, once the user
  /// has picked one; null is automatic.
  final String? strengthCardExerciseId;

  double get barWeightKg => customBarWeightKg ?? defaultBarWeightKg(weightUnit);

  double get ezBarWeightKg =>
      customEzBarWeightKg ?? defaultEzBarWeightKg(weightUnit);

  double get trapBarWeightKg =>
      customTrapBarWeightKg ?? defaultTrapBarWeightKg(weightUnit);

  /// The weight of [bar]: the EZ bar, the trap bar, or else the barbell.
  double barWeightKgFor(Equipment bar) => switch (bar) {
    Equipment.ezBar => ezBarWeightKg,
    Equipment.trapBar => trapBarWeightKg,
    _ => barWeightKg,
  };

  /// Largest first.
  List<Plate> get plates => customPlates ?? defaultPlates(weightUnit);

  static double defaultBarWeightKg(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 20,
    WeightUnit.lb => 45 * kgPerLb,
  };

  static double defaultEzBarWeightKg(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 10,
    WeightUnit.lb => 25 * kgPerLb,
  };

  static double defaultTrapBarWeightKg(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 25,
    WeightUnit.lb => 55 * kgPerLb,
  };

  static List<Plate> defaultPlates(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => const [
      Plate(weightKg: 25, pairs: 4),
      Plate(weightKg: 20, pairs: 1),
      Plate(weightKg: 15, pairs: 1),
      Plate(weightKg: 10, pairs: 1),
      Plate(weightKg: 5, pairs: 1),
      Plate(weightKg: 2.5, pairs: 1),
      Plate(weightKg: 1.25, pairs: 1),
    ],
    WeightUnit.lb => [
      for (final (lb, pairs) in const [
        (45.0, 4),
        (35.0, 1),
        (25.0, 1),
        (10.0, 2),
        (5.0, 1),
        (2.5, 1),
      ])
        Plate(weightKg: lb * kgPerLb, pairs: pairs),
    ],
  };

  UserSettings copyWith({
    WeightUnit? weightUnit,
    LengthUnit? lengthUnit,
    ThemePreference? themePreference,
    EffortScale? effortScale,
    bool? askEffort,
    ProgressionMode? progression,
    Map<String, double>? progressionSteps,
    WeekStart? weekStart,
    AppLanguage? language,
    RestTimerSettings? restTimer,
    bool? keepScreenOn,
    bool? platesInWorkout,
    bool? platesCollapsed,
    WarmupSettings? warmups,
    Set<Tip>? seenTips,
    int? stepGoal,
    int? muscleHintPlays,
    WorkoutReminderSettings? workoutReminder,
    MeasurementReminderSettings? measurementReminder,
    double? customBarWeightKg,
    double? customEzBarWeightKg,
    double? customTrapBarWeightKg,
    List<Plate>? customPlates,
    Set<BodyMeasurement>? customTrackedMeasurements,
    String? strengthCardExerciseId,
    bool automaticStrengthCard = false,
    bool standardEquipment = false,
  }) => UserSettings(
    weightUnit: weightUnit ?? this.weightUnit,
    lengthUnit: lengthUnit ?? this.lengthUnit,
    themePreference: themePreference ?? this.themePreference,
    effortScale: effortScale ?? this.effortScale,
    askEffort: askEffort ?? this.askEffort,
    progression: progression ?? this.progression,
    progressionSteps: progressionSteps ?? this.progressionSteps,
    weekStart: weekStart ?? this.weekStart,
    language: language ?? this.language,
    restTimer: restTimer ?? this.restTimer,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    platesInWorkout: platesInWorkout ?? this.platesInWorkout,
    platesCollapsed: platesCollapsed ?? this.platesCollapsed,
    warmups: warmups ?? this.warmups,
    seenTips: seenTips ?? this.seenTips,
    stepGoal: stepGoal ?? this.stepGoal,
    muscleHintPlays: muscleHintPlays ?? this.muscleHintPlays,
    workoutReminder: workoutReminder ?? this.workoutReminder,
    measurementReminder: measurementReminder ?? this.measurementReminder,
    customBarWeightKg: standardEquipment
        ? null
        : customBarWeightKg ?? this.customBarWeightKg,
    customEzBarWeightKg: standardEquipment
        ? null
        : customEzBarWeightKg ?? this.customEzBarWeightKg,
    customTrapBarWeightKg: standardEquipment
        ? null
        : customTrapBarWeightKg ?? this.customTrapBarWeightKg,
    customPlates: standardEquipment ? null : customPlates ?? this.customPlates,
    customTrackedMeasurements:
        customTrackedMeasurements ?? this.customTrackedMeasurements,
    strengthCardExerciseId: automaticStrengthCard
        ? null
        : strengthCardExerciseId ?? this.strengthCardExerciseId,
  );

  /// With the Strength card showing exercise [id]; null is automatic.
  UserSettings withStrengthCardExercise(String? id) =>
      copyWith(strengthCardExerciseId: id, automaticStrengthCard: id == null);

  /// With [bar] (the EZ bar, the trap bar, or else the barbell) weighing
  /// [kg].
  UserSettings withBarWeight(Equipment bar, double kg) => switch (bar) {
    Equipment.ezBar => copyWith(customEzBarWeightKg: kg),
    Equipment.trapBar => copyWith(customTrapBarWeightKg: kg),
    _ => copyWith(customBarWeightKg: kg),
  };

  /// Drops the custom bars and plates, back to the standard set of the unit.
  UserSettings withStandardEquipment() => copyWith(standardEquipment: true);

  /// Whether this changes something of [shown] by building on it: a list,
  /// which holds the rest of that list too, or the start of the measurement
  /// reminder's series. That is only right when [shown] is what the user has
  /// stored.
  bool buildsOn(UserSettings shown) =>
      measurementReminder.from != shown.measurementReminder.from ||
      customPlates != shown.customPlates ||
      customTrackedMeasurements != shown.customTrackedMeasurements ||
      warmups.custom != shown.warmups.custom;

  @override
  List<Object?> get props => [
    weightUnit,
    lengthUnit,
    themePreference,
    effortScale,
    askEffort,
    progression,
    progressionSteps,
    weekStart,
    language,
    restTimer,
    keepScreenOn,
    platesInWorkout,
    platesCollapsed,
    warmups,
    seenTips,
    stepGoal,
    muscleHintPlays,
    workoutReminder,
    measurementReminder,
    customBarWeightKg,
    customEzBarWeightKg,
    customTrapBarWeightKg,
    customPlates,
    customTrackedMeasurements,
    strengthCardExerciseId,
  ];
}
