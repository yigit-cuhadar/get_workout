import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/subscription/domain/subscription_usecases.dart';
import 'package:get_workout/features/subscription/domain/trial.dart';

import '../../fake_trial_reminder.dart';

void main() {
  const week = OfferPeriod(1, PeriodUnit.week);
  const threeDays = OfferPeriod(3, PeriodUnit.day);
  const twoDays = OfferPeriod(2, PeriodUnit.day);
  const month = OfferPeriod(1, PeriodUnit.month);
  final today = DateTime(2026, 12, 11, 15, 30);

  group('trial timeline', () {
    test('a week: today, the reminder on day 5, the charge on day 7', () {
      expect(trialTimeline(today, week, mayNotify: true), [
        (milestone: TrialMilestone.start, day: 0),
        (milestone: TrialMilestone.reminder, day: 5),
        (milestone: TrialMilestone.charge, day: 7),
      ]);
    });

    test('without leave to notify, no reminder is promised', () {
      expect(trialTimeline(today, week, mayNotify: false), [
        (milestone: TrialMilestone.start, day: 0),
        (milestone: TrialMilestone.charge, day: 7),
      ]);
    });

    test('a trial no longer than the lead has no reminder', () {
      expect(
        trialTimeline(today, twoDays, mayNotify: true).map((s) => s.milestone),
        [TrialMilestone.start, TrialMilestone.charge],
      );
      expect(trialTimeline(today, threeDays, mayNotify: true)[1], (
        milestone: TrialMilestone.reminder,
        day: 1,
      ));
    });

    test('a month counts its calendar days', () {
      expect(trialDays(DateTime(2027, 2, 3), month), 28);
      expect(trialDays(DateTime(2026, 12, 11), month), 31);
    });
  });

  group('reminder time', () {
    test('two days before the end, at ten', () {
      expect(trialReminderAt(today, week), DateTime(2026, 12, 16, 10));
      expect(
        trialReminderAt(DateTime(2027, 1, 20, 9), month),
        DateTime(2027, 2, 18, 10),
      );
    });

    test('none for a trial the timeline shows no reminder in', () {
      expect(trialReminderAt(today, twoDays), isNull);
      expect(trialReminderAt(DateTime(2026, 12, 11, 9), twoDays), isNull);
      expect(
        trialReminderAt(DateTime(2026, 12, 11, 11), threeDays),
        DateTime(2026, 12, 12, 10),
      );
    });
  });

  group('ScheduleTrialReminder', () {
    late FakeTrialReminder reminder;
    late FixedNotificationAccess access;

    setUp(() {
      reminder = FakeTrialReminder();
      access = FixedNotificationAccess(granted: true);
    });

    test('schedules the reminder with its text', () async {
      final result = await ScheduleTrialReminder(reminder, access)((
        start: today,
        trial: week,
        title: 'Ends soon',
        body: 'Cancel before',
      ));
      expect(result, isA<Ok<void>>());
      expect(reminder.scheduled, [
        (
          at: DateTime(2026, 12, 16, 10),
          title: 'Ends soon',
          body: 'Cancel before',
        ),
      ]);
    });

    test('schedules nothing without leave to notify', () async {
      access.granted = false;
      await ScheduleTrialReminder(reminder, access)((
        start: today,
        trial: week,
        title: 't',
        body: 'b',
      ));
      expect(reminder.scheduled, isEmpty);
    });

    test('schedules nothing for a trial too short', () async {
      await ScheduleTrialReminder(reminder, access)((
        start: today,
        trial: twoDays,
        title: 't',
        body: 'b',
      ));
      expect(reminder.scheduled, isEmpty);
    });
  });
}
