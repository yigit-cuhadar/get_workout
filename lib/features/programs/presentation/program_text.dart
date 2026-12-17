import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/domain/user_settings.dart';
import '../../workout/presentation/workout_text.dart';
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
    return target == null ? sets : '$sets · ${liftedWeightText(target, unit)}';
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

  /// "Nov 9–15", or "Oct 30–Nov 5" across two months.
  String dateRange(CalendarDate first, CalendarDate last) {
    final monthDay = DateFormat.MMMd(localeName);
    return progressWeekRange(
      monthDay.format(first.toLocalDateTime()),
      first.month == last.month
          ? '${last.day}'
          : monthDay.format(last.toLocalDateTime()),
    );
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
