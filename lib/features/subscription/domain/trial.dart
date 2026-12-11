import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';

/// The end of a [trial] started at [start], by the calendar.
DateTime trialEnd(DateTime start, OfferPeriod trial) {
  final count = trial.count;
  return switch (trial.unit) {
    PeriodUnit.day => _shifted(start, days: count),
    PeriodUnit.week => _shifted(start, days: count * 7),
    PeriodUnit.month => _shifted(start, months: count),
    PeriodUnit.year => _shifted(start, months: count * 12),
  };
}

DateTime _shifted(DateTime start, {int days = 0, int months = 0}) => DateTime(
  start.year,
  start.month + months,
  start.day + days,
  start.hour,
  start.minute,
  start.second,
);

/// The days a [trial] started on [today] lasts.
int trialDays(DateTime today, OfferPeriod trial) {
  final day = DateTime.utc(today.year, today.month, today.day);
  final end = trialEnd(day, trial);
  return DateTime.utc(end.year, end.month, end.day).difference(day).inDays;
}

/// How many days before a trial ends the app reminds the user.
const trialReminderLead = 2;

/// One line of the paywall's trial timeline.
enum TrialMilestone {
  /// Premium unlocks today.
  start,

  /// The app reminds the user that the trial ends soon.
  reminder,

  /// The trial ends and the price is charged.
  charge,
}

/// The paywall's trial timeline for a [trial] started on [today]: each
/// milestone with the day it falls on (0 is today). The reminder shows
/// only when the app [mayNotify] and the trial is longer than the lead.
List<({TrialMilestone milestone, int day})> trialTimeline(
  DateTime today,
  OfferPeriod trial, {
  required bool mayNotify,
}) {
  final days = trialDays(today, trial);
  return [
    (milestone: TrialMilestone.start, day: 0),
    if (mayNotify && days > trialReminderLead)
      (milestone: TrialMilestone.reminder, day: days - trialReminderLead),
    (milestone: TrialMilestone.charge, day: days),
  ];
}

/// The local hour the trial reminder shows at.
const trialReminderHour = 10;

/// When to remind of a [trial] started at [start]: [trialReminderLead]
/// days before it ends, at [trialReminderHour]. Null for a trial the
/// paywall's timeline shows no reminder in ([trialTimeline]), or when that
/// is not after [start].
DateTime? trialReminderAt(DateTime start, OfferPeriod trial) {
  if (trialDays(start, trial) <= trialReminderLead) return null;
  final end = trialEnd(start, trial);
  final at = DateTime(
    end.year,
    end.month,
    end.day - trialReminderLead,
    trialReminderHour,
  );
  return at.isAfter(start) ? at : null;
}

/// The device's one notification reminding that a trial ends soon.
abstract interface class TrialReminder {
  /// Replaces any reminder scheduled before.
  Future<Result<void>> schedule(
    DateTime at, {
    required String title,
    required String body,
  });

  Future<Result<void>> cancel();
}
