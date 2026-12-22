# Notifications

## Reminders

`settings.reminders`: a workout reminder (time of day) and a measurement
reminder (every 1, 2 or 4 weeks from a first date, which gives its weekday).
Both are off by default.

- Workout: one local notification at that time on every date the schedule
  plans a day for, 28 days ahead; none for a day already done on that date,
  once the program has run its length, or for a locked premium copy. Only the
  next day is named; later ones name the program, as they are due only if the
  user keeps to the plan.
- Measurement: the next four occurrences, except dates with a measurement day
  (quick weight logs do not count). Picking the series' own weekday or cadence
  changes nothing; another weekday restarts the series on that day's next
  date.
- They are planned only while the app runs: after four weeks unopened none
  remain.
- Replanned on every program list, settings or measurement-day change, user
  change and resume. While settings, programs or measured dates load or fail,
  or a premium copy's status is unknown, pending ones are left, so a start
  never drops reminders. A reminder turned off is always cleared; a user
  change or sign-out drops them at once.
- They do not ask for exact alarms on Android, so they may fire up to an hour
  late.

## Ids and channels

Ids must stay distinct across features:

| Id | Notification | Android channel |
|---|---|---|
| 1 | Rest over | one per rest sound (`spec/app-shell-settings-and-onboarding.md` › Rest sound) |
| 2, 3 | Android lock screen: rest countdown, workout in progress | `rest` |
| 4 | A workout that ended itself | `workout` |
| 5 | Trial about to end | `workout` |
| 100-127 | Workout reminders, by date | `workout` |
| 200-203 | Measurement reminders, by occurrence | `workout` |
| 300 | Announcement while the app is in front | `workout` |

`workout` and `rest` are created at app start, with no permission needed, so a
pushed announcement finds `workout` first.

## Taps

A workout reminder opens Today, or stays on the workout in progress if that is
in front. A measurement reminder opens a new measurement day unless one is
open. An announcement opens its link, else Today. A tap that launches the app
waits until past splash, onboarding and email verification, and any tap until
the onboarding or `appOpen` paywall is closed.

## Permission

- Turning on a reminder, or the rest notification in the settings, asks in the
  app first (unless already allowed), then the system. After a refusal the
  wish is stored as on anyway and the app's notification settings are offered;
  declining the app's own question changes nothing.
- While the device refuses, the Reminders group starts with a notice that asks
  on a never-asked device, else opens the settings. Platforms report
  never-asked as refused, so every request writes a marker file
  (`notifications_asked`, app support).
- Flow, permission state and marker are forge_notifications'; the app passes
  the text.

## Announcements

How the app receives them. Topics, foreground display and the token are
forge_messaging's.

- One FCM topic per app language, `announcements_<locale>`, in the settings'
  language (Automatic is the phone's), followed once notifications are
  allowed; other languages' topics are left. While a signed-in user's settings
  load nothing is followed.
- The device also follows `announcements_<locale>_free` or `_premium` per the
  Premium entitlement and leaves the other; while that is unknown it leaves
  both. Everyone stays on the plain topic too, which old app versions follow.
  Follows run one at a time, so two changes never interleave.
- Without a push token (iOS before its APNs token arrived) nothing is
  followed; like a failed subscription, it is retried on the next resume.
  Allowing notifications never waits for the subscription.
- FCM auto-init is off in native config
  (`firebase_messaging_auto_init_enabled`, `FirebaseMessagingAutoInitEnabled`)
  and turned on only when following, so a device that never allows
  notifications gets no token. The token is stored on the device record
  (`spec/admin-panel.md` › Device records).
- In the background the system shows the message; in front the app shows a
  local notification.
- Any payload that is not a reminder's or the workout's is an announcement's.
  Its link opens only if it is an in-app path (`isAppLink`) that this
  version's router matches and that lies past the start (not `/`, splash,
  onboarding, email verification or the suggested program), else Today. A page
  above the tabs (paywall, generator, workout) is pushed onto the open pages
  so closing returns there, and the tap stays when it is already open; a tab
  page is gone to.

## iOS push set-up

The APNs key W3KP8AP8K2 is uploaded to both Firebase projects.

## Sending announcements

The admin panel's Announcements page calls `sendAnnouncement`
(`spec/data-model.md` › Cloud Functions has idempotency and failure rules) for
a language and an audience, now or scheduled, after a confirmation that it
cannot be recalled. Each language needs its own send.

- Title at most 65, body at most 240 characters after trimming (UTF-16 units
  on both sides; longer is cut off on most lock screens).
- Each send carries a random request id, reused for the same text and
  language; a new id only for other text or after a send went through, so a
  retry after an unclear failure never sends twice.
- A request still `sending` 5 minutes after `requestedAt` shows as unknown:
  check a device before resending. Nothing recovers it by itself.
- Messages have a 3-day TTL, so a dated announcement is dropped rather than
  arriving weeks late.
- Schedule: the admin's local time, from a minute to 30 days away, rechecked
  on Schedule. Scheduled ones can be cancelled and stay in the history.
- A test send goes to the admin's own devices, carries the link, shows its
  result apart and is not recorded.
- Where it opens is picked from fixed screens, an exercise, a catalogue
  program or a custom path: `lib/admin/announcement_destinations.dart`, wired
  in `lib/admin/admin_bootstrap.dart`. The form is forge_admin's.
