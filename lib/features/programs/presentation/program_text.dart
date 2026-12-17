import 'package:intl/intl.dart';

import '../../../core/ltr_figure.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/domain/user_settings.dart';
import '../domain/calendar_date.dart';
import '../domain/program.dart';
import '../domain/program_validation.dart';

extension ProgramText on AppLocalizations {
  /// The day's name, or "Day n" when it has none.
  String dayName(ProgramDay day, int index) {
    final name = day.name.trim();
    return name.isEmpty ? programDayDefault(index + 1) : name;
  }

  /// How a week of [program]'s volume counts its days: [daysAWeek] (see
  /// `ProgramListState.daysAWeek`) naming each day done other than once,
  /// "By your training days · Upper ×2, Lower ×2", or each day once.
  String volumeBasis(Program program, Map<int, int>? daysAWeek) {
    final days = [
      if (daysAWeek != null)
        for (final (index, day) in program.days.indexed)
          if ((daysAWeek[index] ?? 0) case final times when times != 1)
            programVolumeDayTimes(dayName(day, index), times),
    ];
    return days.isEmpty
        ? programVolumeEachDayOnce
        : programVolumeByDays(days.join(listSeparator));
  }

  /// A day's card title, "Day 2 · Pull", or "Day 2" without a name.
  String dayTitle(int index, String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty
        ? programDayDefault(index + 1)
        : programDayTitle(index + 1, trimmed);
  }

  /// `3 × 8–12`, `3 × 10` or `3 × 45 s`, with the target weight if any.
  String itemSummary(ProgramItem item, WeightUnit unit) {
    final duration = item.durationS;
    final work = duration != null ? programSeconds(duration) : itemReps(item);
    final target = item.targetKg;
    final sets = programSetsTimes(item.sets, work);
    return target == null
        ? sets
        : '$sets$partSeparator${liftedWeightText(target, unit)}';
  }

  /// The reps of [item]: `8` or `6–8`.
  String itemReps(ProgramItem item) {
    final min = item.repMin;
    final max = item.repMax;
    return min == null || max == null || min == max
        ? '${min ?? max ?? ''}'
        : programRepRange(min, max);
  }

  /// A rest of [seconds] on a clock: `1:30`.
  String restClock(int seconds) =>
      '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';

  /// A total (volume), to one decimal.
  String weightText(double kg, WeightUnit unit) =>
      _weightText(unit.fromKg(kg), unit, 1);

  /// One lifted weight, as [WeightUnitConversion.shown] shows it.
  String liftedWeightText(double kg, WeightUnit unit) =>
      _weightText(unit.shownFromKg(kg), unit, 2);

  /// An estimated one-rep max, as [WeightUnitConversion.estimatedFromKg]
  /// shows it.
  String estimatedWeightText(double kg, WeightUnit unit) =>
      _weightText(unit.estimatedFromKg(kg), unit, 2);

  /// [estimatedWeightText]'s number alone, for a figure with its unit apart.
  String estimatedWeightNumber(double kg, WeightUnit unit) =>
      _weightNumber(unit.estimatedFromKg(kg), 2);

  String _weightNumber(double value, int maxDecimals) =>
      (NumberFormat.decimalPattern(
        localeName,
      )..maximumFractionDigits = maxDecimals).format(value);

  /// Kept left to right in a right-to-left language, so a weight alone
  /// reads `102 kg` as it does inside a set (`82.5 kg × 7`).
  String _weightText(double value, WeightUnit unit, int maxDecimals) {
    final number = _weightNumber(value, maxDecimals);
    return ltrFigure(switch (unit) {
      WeightUnit.kg => programWeightKg(number),
      WeightUnit.lb => programWeightLb(number),
    });
  }

  String weightUnitLabel(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => unitKg,
    WeightUnit.lb => unitLb,
  };

  /// Rounded to whole minutes, at least one.
  String estimateText(Duration duration) {
    final minutes = (duration.inSeconds / 60).round();
    return programEstimate(minutes < 1 ? 1 : minutes);
  }

  /// "Superset A" for two items, "Circuit A" for more.
  String groupLabel(String group, int size) =>
      size == 2 ? programSuperset(group) : programCircuit(group);

  /// Short weekday name of ISO weekday [weekday].
  String weekdayShort(int weekday) =>
      // 1 January 2024 was a Monday.
      DateFormat.E(localeName).format(DateTime(2024, 1, weekday));

  /// The weekday of a date box (`ListRowDateBox`) on [date]: the short
  /// name, or the narrow one in languages whose short names do not fit the
  /// box with the room English leaves.
  String dateBoxWeekday(DateTime date) => DateFormat(
    _narrowDateBox.contains(localeName.split('_').first) ? 'EEEEE' : 'E',
    localeName,
  ).format(date);

  /// Measured at the box's 10px semibold on iOS fonts: their widest short
  /// name takes 24-35px of the box's 40, English's 21.5. Polish ("niedz.",
  /// 28px) stays short: its narrow letters repeat.
  static const _narrowDateBox = {'ar', 'he', 'th', 'vi'};

  /// Full weekday name of ISO weekday [weekday].
  String weekdayLong(int weekday) =>
      DateFormat.EEEE(localeName).format(DateTime(2024, 1, weekday));

  /// [weekdays] in the order of a week starting on [firstWeekday].
  String weekdayList(List<int> weekdays, int firstWeekday) =>
      weekdaysFrom(firstWeekday)
          .where(weekdays.contains)
          .map(weekdayShort)
          .join(listSeparator);

  String planDate(CalendarDate date) =>
      DateFormat.MMMEd(localeName).format(date.toLocalDateTime());

  /// "Dec 14–20" or "14.–20. Dez." in the locale's month-day pattern, or
  /// "Oct 30–Nov 5" across two months; one date when [first] is [last].
  String dateRange(CalendarDate first, CalendarDate last) {
    final monthDay = DateFormat.MMMd(localeName);
    final (from, to) = (first.toLocalDateTime(), last.toLocalDateTime());
    if (first == last) return monthDay.format(from);
    // The pattern around its day field, outside quoted literals. A unit
    // glued to the day goes with each day ("d. MMM" gives "14.–20. Dez.",
    // "M月d日" gives "12月14日〜20日"), but not a dot that ends the date
    // ("MMM d." gives "dec. 14–20.").
    final parts = RegExp(
      r"^((?:[^'d]|'[^']*')*)(d+)((?:[^\s'A-Za-z.]|\.(?=.))*)(.*)$",
    ).firstMatch(monthDay.pattern!);
    if (first.month != last.month || first.year != last.year || parts == null) {
      return progressWeekRange(monthDay.format(from), monthDay.format(to));
    }
    // Not DateFormat('d'): intl reads that as a skeleton, "d日" in Japanese.
    final number = NumberFormat('0' * parts[2]!.length, localeName);
    String day(CalendarDate date) => '${number.format(date.day)}${parts[3]}';
    final days = progressWeekRange(day(first), day(last));
    return DateFormat("${parts[1]}'$days'${parts[4]}", localeName).format(from);
  }

  String programIssueText(ProgramIssue issue) => switch (issue) {
    ProgramIssue.nameMissing => programErrorNameMissing,
    ProgramIssue.nameTooLong => programErrorNameTooLong(
      ProgramLimits.maxNameLength,
    ),
    ProgramIssue.lengthWeeksOutOfRange => programErrorLength(
      ProgramLimits.minLengthWeeks,
      ProgramLimits.maxLengthWeeks,
    ),
    ProgramIssue.noDays => programErrorNoDays,
    ProgramIssue.tooManyDays => programErrorTooManyDays(ProgramLimits.maxDays),
  };

  String dayIssueText(DayIssue issue) => switch (issue) {
    DayIssue.nameTooLong => programErrorDayName(ProgramLimits.maxDayNameLength),
    DayIssue.noItems => programErrorNoItems,
    DayIssue.tooManyItems => programErrorTooManyItems(
      ProgramLimits.maxItemsPerDay,
    ),
  };

  String itemIssueText(ItemIssue issue) => switch (issue) {
    ItemIssue.exerciseUnavailable => programErrorUnavailable,
    ItemIssue.setsOutOfRange => programErrorSets(
      ProgramLimits.minSets,
      ProgramLimits.maxSets,
    ),
    ItemIssue.repsMissing => programErrorRepsMissing,
    ItemIssue.repsOutOfRange => programErrorReps(
      ProgramLimits.minReps,
      ProgramLimits.maxReps,
    ),
    ItemIssue.repRangeInverted => programErrorRepRange,
    ItemIssue.durationMissing => programErrorDurationMissing,
    ItemIssue.durationOutOfRange => programErrorDuration(
      ProgramLimits.minDurationS,
      ProgramLimits.maxDurationS ~/ 60,
    ),
    ItemIssue.restOutOfRange => programErrorRest(ProgramLimits.maxRestS),
    ItemIssue.targetOutOfRange => programErrorTarget,
    ItemIssue.wrongTarget => programErrorWrongTarget,
    ItemIssue.groupInvalid => programErrorGroup,
  };
}
