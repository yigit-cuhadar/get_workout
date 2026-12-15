# Notifications


- **Reminders**: `settings.reminders` holds a workout reminder (time of day)
  and a measurement reminder (every 1, 2 or 4 weeks from a first date, which
  gives its weekday); both off by default.
  - Workout: one local notification at the time on every date the schedule
    plans a day for, 28 days ahead (≤ 28 pending); none for a day done on that
    date, once the program has run its length, or for a locked premium copy.
    Only the next day is named; later ones name the program (due only if the
    user keeps to the plan).
  - Measurement: the next four occurrences except dates with a measurement day
    (quick weight logs do not count), so a measured one leaves three and ids
    stay distinct. Picking the series' own weekday or cadence changes nothing;
    another weekday restarts the series on that day's next date.
  - Horizon: planned only while the app runs, so after four weeks unopened no
    workout reminders remain and the measurement one stops after its four.
  - Replanned on every program list, settings or measurement-day change, user
    change and resume; equal pending reminders stay. While settings, programs
    or measured dates load or fail, or a premium copy's status is unknown,
    pending ones are left, so a start never drops reminders; a reminder turned
    off is always cleared; a user change or sign-out drops them at once.
  - Ids: rest 1; Android lock-screen rest countdown 2, workout in progress 3;
    workout 100-127 (by date); measurement 200-203 (by occurrence);
    announcement in front 300. Android channels: `workout` for all but the rest
    countdown (`rest`); both created at notification init on app start (no
    permission needed), so a pushed announcement finds `workout` first.
    Reminders do not ask for exact alarms on Android (may fire up to an hour
    late).
  - Taps: workout reminder opens Today (stays on the workout in progress if
    that is in front), measurement reminder a new measurement day (unless one
    is open), announcement its link, else Today. A launch tap waits until past
    splash, onboarding and email verification.
  - Permission: turning on a reminder, or the rest notification in settings,
    asks in-app first (unless already allowed), then the system; after a
    refusal the wish is stored on anyway and the app's notification settings
    are offered; declining the in-app question changes nothing. While the device
    refuses, the Reminders group starts with a notice that asks on a never-asked
    device, else opens settings. Platforms read never-asked as refused, so a
    marker file (`notifications_asked`, app support) is written by every
    request. Flow, permission state and marker are forge_notifications'; the
    app passes the text.
- **Announcements**: FCM topics `announcements_<locale>` (`announcements_en`
  in v1), followed once notifications are allowed, for the device language,
  leaving other languages'. Notification messages: the system shows them in
  background (Android channel `workout`, icon `ic_notification`); in front the
  app shows a local notification. A tap opens `data.link` (forge_messaging
  passes it as tap payload, in-front notification too), else Today. Any payload
  not a reminder's or the workout's is an announcement's; the link opens only
  if it is an in-app path (`isAppLink`) this version's router matches and
  reads, past the start (not `/`, splash, onboarding, email verification or the
  suggested program), else Today. A page above the tabs (paywall, generator,
  workout) is pushed onto open pages so closing returns there, and the tap
  stays when that page is already open; a tab page is gone to. App versions
  before links open Today. The device also follows `announcements_<locale>_free`
  or `_premium` per the Premium entitlement, leaving the other, switching on
  change; while unknown the tier topics are left. Everyone stays on the plain
  topic, which pre-split app versions follow. Follows run one at a time, so
  two Premium changes never interleave. Without a push token (iOS without APNs
  token yet) nothing is followed (`follow` answers false) and, like a failed
  subscription, it is retried on the next resume.
  Allowing notifications never waits for the subscription. FCM auto-init is off
  in native config (`firebase_messaging_auto_init_enabled`,
  `FirebaseMessagingAutoInitEnabled`) and on only when following, so a device
  that never allows notifications gets no token. The push token is stored on
  the install's device record (Admin panel › Device records). Topics,
  foreground display and token are forge_messaging's; the app passes prefix,
  languages, segments `free`/`premium`, id 300, the payload and the `workout`
  channel, the same `NotificationChannel` `LocalNotifications` creates (the
  manifest's FCM default).
- **iOS push set-up**: APNs key W3KP8AP8K2 is uploaded to both Firebase
  projects (dev and prod). The first topic follow right after allowing may find
  no APNs token yet; it then follows at the next resume or start.
- **Sending announcements**: the admin Announcements page calls
  `sendAnnouncement` (`spec/data-model.md` › Cloud Functions: idempotency and failure
  rules) for a language of `languages` and an audience (everyone, free,
  Premium), now or scheduled, after a confirmation that it cannot be recalled.
  Title ≤ 65, body ≤ 240 chars after trimming (UTF-16 units both sides; longer
  is cut off on most lock screens). Each send carries a random request id,
  reused for the same trimmed text and language; a new id only for other text
  or after a send went through, so a retry after an unclear failure never sends
  twice. History: `announcements/{requestId}`, latest 50. A request still
  `sending` 5 minutes after `requestedAt` shows as unknown (check a device
  before resending); nothing recovers it automatically. Messages carry Android
  channel `workout`, APNs `sound: default` and a 3-day TTL, so a dated
  announcement is dropped rather than arriving weeks late.
  - Schedule: defaults to the next full hour at least an hour away, admin's
    local time; under a minute or over 30 days away is refused with the reason,
    rechecked on Schedule. After a send the form keeps language and audience
    and returns to Now. Scheduled rows sort soonest first and can be cancelled
    after a confirmation; cancelled ones stay in history.
  - A test send goes to the admin's own devices, shows its result apart, is not
    recorded, and carries the link too.
  - Opens (layout C, https://claude.ai/artifact/NPkxZ34rm7zdjnJRpdt6V3): below
    Body, a choice of Today (default, no link), Programs, Program generator,
    Premium (paywall), Progress, An exercise, A catalogue program and Custom
    path…; beside it a search for the exercise or program (name or id, every
    status, first 20 by name, from the panel's own lists) or the path. A hint
    line says the link sent or what is missing. Confirmation and history say
    where it opens (a fixed screen by name, an item's link as its path). After
    a send the choice returns to Today. Destinations:
    `lib/admin/announcement_destinations.dart`, wired in
    `admin_bootstrap.dart`; the form is forge_admin's.
