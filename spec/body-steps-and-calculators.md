# Body, steps and calculators


- **Weight log and measurement days** (Progress → Body): a quick log is an
  entry with only `weightKg` (today keeps the current time, another day is
  noon). A measurement day is a step flow: weight → each tracked measurement →
  front, right, left, back photos; every step skippable, the last saves,
  nothing entered saves nothing. Edit re-runs the form or flow prefilled:
  skipping keeps the stored value (a value typed there is dropped); only an
  emptied field with Next clears one; an entry's own measurements stay steps
  even if no longer tracked; a value left as shown keeps its stored metric
  value exactly. Leaving asks first when a value changed or a picture was
  taken. The flow loads previous photos itself, so it works when opened first
  (e.g. from a reminder). A tracked pair (upper arm, forearm, thigh, calf)
  shares one step with Left and Right fields, skipped/cleared per field.
  - `settings.trackedMeasurements` is stored only once the user chooses; any
    stored list counts as chosen. Default until then: chest, waist, hips, both
    upper arms and thighs, plus the body-fat measurements of the profile's sex
    once known. Edited from the flow's app bar.
  - Limits: weight 30-300 kg (as profile), measurements 10-250 cm; values are
    typed to one decimal in the user's unit, so half a shown step of slack lets
    the shown limits pass (66.1 and 661.4 lb, 3.9 in).
  - Saving or deleting an entry sets `profile.weightKg` to the most recent
    dated entry with a weight (calculators and target distance use it); with
    none it is left. A weight given elsewhere (onboarding) is logged as a quick
    weigh-in dated now, unless that day already has one.
  - Firestore rules validate `bodyEntries` (date timestamp, numeric
    `weightKg`, `measurements`/`photos` maps whose known keys hold numbers and
    strings).
- **Body page**: Overview and Compare (Measurement summary below).
  Overview's three figures: latest weigh-in, newest body fat, and their lean
  mass, each changed against the measurement day before the newest, counted
  only for values dated after it. The chart shows up to three user-picked
  series: weight, body fat, fat mass, lean mass and every measurement as
  lines; weekly sets and daily steps (week average, today's partial day left
  out) as bars; plus the target weight line while weight shows. Weight carries
  a rolling 7-day average (mean of weigh-ins in the 7 days ending on each,
  within the range). Each series has its own scale; tapping a day shows that
  date's values (a pair as the mean of its sides). Series and ranges beyond
  weight, body fat and 2 weeks are Premium (`spec/premium-scope.md` ›
  Charts); ranges are Strength's, the range control shows only with entries older
  than 2 weeks. Daily steps only where the health store can be read; under
  "All" they go back to the oldest body entry or one year, whichever is older.
  The series choice is device-only (one JSON file per user in app support), so
  no data model field; a new device starts from the default (weight, plus body
  fat once an entry has one); an unreadable file counts as not chosen.
- **Body fat** (derived, never stored): US Navy, the calculators' formula,
  from an entry's measurements and the profile's sex and height. Waist is
  measured at its narrowest, abdomen at the navel, so men need `neck` +
  `abdomen`, women `neck` + `waist` + `hips`; one mapping, shared with the
  calculators' prefill, says which is the formula's waist. Missing or rejected
  values show none. One decimal, as a chart series (once some entry has one),
  in history rows, on the entry and in compare. "Measurements to track" has a
  Body fat box: ticked exactly while all its measurements are tracked (nothing
  stored); ticking ticks them, unticking unticks those outside the standard set
  (men: neck and abdomen; women: neck); if none would change it stays ticked
  and says to untick one. Without sex or height it links to profile details.
  Each measurement step shows a one-line tape-placement hint.
- **Camera orientation**: the photo camera holds the screen and capture in
  portrait. `camera_avfoundation` 0.11.1 turns the iPhone 17 family's Center
  Stage front camera 90° wrong (flutter/flutter#196204, no fix released), so
  the app overrides it with a patched copy in `third_party/camera_avfoundation`
  (pristine 0.11.1 minus `example/`; changes marked `PATCH` in
  `DefaultCamera.swift`). The patch applies fixed angles relative to the
  connection's starting rotation; `RotationCoordinator` follows physical
  orientation and cannot honour the portrait lock.
- **Measurement summary** (`/progress/body/summary/:id`): opened in place of
  the flow right after a new measurement day is saved, never after an edit.
  The same comparison is the Body page's Compare view, opened for a day from
  its page at `/progress/body?compare=<id>`. Without a link Compare shows the
  newest measurement day that has an earlier one, else the only one alone, else
  that there is none; the later day can be picked among days after the earlier.
  A measurement day is an entry with measurements or photos (not quick weight
  logs, as for reminders). Baseline: a measurement day before the entry, the
  previous by default, or the oldest or any other; the control shows only with
  two or more; a chosen day deleted or moved after the entry falls back to the
  previous. Body fat, fat mass and lean mass use each day's own weight (fat and
  lean mass need the later day's); otherwise a notice says what is missing (sex
  or height with a profile link, measurements, rejected values, the day's
  weight). Every value either day has shows before → after with the difference.
  Target (hidden without a target weight or that day's weight): an estimated
  date at the rate between the days, only when not reached (within 0.05 kg),
  the earlier day has a weight, the days are ≥ 7 days apart, the weight moved
  toward the target, and the date is within 2 years from now; else the
  distance, or reached. Photos of every pose either day has go on Forge's
  before/after slider; missing ones are fetched from backup once per screen.
  Without an earlier day: the day's values without changes, the target, and
  photos without a slider.
- **Photos**: private app storage plus Cloud Storage backup; never the gallery
  or device backups: Android's `res/xml/data_extraction_rules.xml` and
  `backup_rules.xml` exclude `files/users/` and `files/body_photo_backup.json`;
  iOS sets `isExcludedFromBackup` on the photos' folder (channel
  `getworkout/backup_exclusion` in `AppDelegate.swift`).
  - Taking: `forge_camera`'s ghost camera (previous photo of the pose at 35%
    over the preview, mirrored with a mirrored front preview); back camera
    first. Stored shrunk, upright, metadata (location) stripped, in app support
    at the storage path, the same string the entry's `photos` map holds. The
    camera's own file is removed once stored, on retake or skip, and when the
    flow is left. Paths carry a revision (`{pose}-{capture ms}.jpg`), so a
    retake is a new path and every device sees its copy is stale. A photo can
    be retaken, not removed alone.
  - Saving is one change: photos stored, then the entry written, then uploads
    queued; a failure removes what that attempt stored; a retry reuses the
    flow's entry id. Photos a retake replaced, or a deleted entry's, are
    removed (locally and queued for backup) only once the server confirms the
    write; a refused save removes its new photos instead, so an undone change
    leaves nothing.
  - Backup (background): each photo's state (upload, delete, uploaded) is in
    `body_photo_backup.json`, written one save at a time; an unreadable file is
    renamed `.unreadable-<time>` and never overwritten. Work is for whoever is
    signed in, checked before each task; failures stay queued and retry at
    start, sign-in, resume and the next queued change; a newer state for a path
    wins over a running task. Nothing uploads or fetches while signed out. Each
    entries snapshot reconciles: device photos an entry names that the queue
    does not know are queued for upload (lost queue, pre-backup photos). A
    photo missing on the device (new phone, retake elsewhere) is fetched when a
    page shows it.
  - Account deletion stops the user's backup and drops their queue before the
    `deleteAccount` callable runs, so no upload lands after the server deleted
    `users/{uid}/`; it resumes the backup if deletion did not happen, and
    removes the photos with the rest of device data. Guests are backed up like
    accounts (linking keeps the uid). A guest who is left (signed out, or
    replaced by signing in to an existing account) can never return, so their
    device photos and queue are removed then.
  - Orphans: on every sign-in, once the server has answered (a non-cache
    snapshot, unlimited so old entries count, including unsent writes), the
    user's device photos that no entry names, the queue does not know and are
    older than ten minutes are removed (saves stored but never written, or
    refused while the app was closed).
  - `storage.rules`: owner only, `image/jpeg`, under 5 MB, names
    `(front|right|left|back)-<digits>.jpg`.
- **Steps**: read-only from Apple Health / Health Connect via `forge_health`;
  never stored. Platform store in every iOS/Android build; the fake only in
  debug/profile builds on other platforms. The Steps page (Progress tab) reads
  the last 30 days in one call and derives today and the week; reloads on
  resume and pull, never polls. Access: unless granted, a one-screen
  explanation first, the system asked only after "Allow access"; that the user
  was asked is a device marker file (app support), because HealthKit never
  says. An Android refusal offers opening Health Connect and asking again; a
  missing Health Connect offers its store page. On iOS a month of zeros shows a
  hint to allow access in Settings, never a denial. A failed refresh keeps the
  steps and says so. Shows this week (default) or the last 30 days (kept only
  while open), with daily average and goal days over the chart's days before
  today (as on Body; hidden on a period's first day). Goal: `settings.stepGoal`,
  default 10,000, 1,000-50,000 in steps of 100; a typed number rounds to the
  nearest 100. Each change saves at once; the row shows and steps from the
  last pick until its write returns, so quick taps all count, and drops it when
  a save fails. Open: the steps domain imports `forge_health` whole, platform
  code included; import a domain-only library once the package exposes one.
- **Calculators start from what the app knows**: one read of profile and body
  entries on open. Sex, age (current year minus birth year) and height from
  the profile; weight from the newest dated entry with one, else the profile;
  neck, waist, abdomen and hips each from the newest entry that has it (may be
  different days: neck rarely changes, waist drives the result); body fat
  (BMI/FFMI) by US Navy from those when possible; activity from `daysPerWeek`
  (2 light, 3-5 moderate, 6 active). The body fat calculator shows the selected
  sex's waist measurement (men abdomen, women waist), none while sex is
  unknown. 1RM and the macros' calories stay empty (no single source); goal and
  target weight map onto no input. A body-log value shows its measured date
  (body fat: the oldest of its circumferences'); profile values none. Known
  values are starting values only, never written back. A late value fills only
  inputs the user has not changed; a user-saved value is theirs, even cleared.
  An unreadable source adds nothing. Inputs reject out-of-range values; reps
  take 1-100, so a set above 12 reaches its own row message.
  - Bars: units, bar and plates from settings. EZ and trap bars have their own
    weights, defaulting by unit (EZ 10 kg / 25 lb, trap 25 kg / 55 lb) until
    customised; the workout's plate breakdown uses the bar of the exercise's
    equipment (barbell, then trap, then EZ).
  - Calories: daily need is maintenance, with lose/keep/gain rows at 7,700
    kcal per kg: 0.5 and 0.25 kg a week, or 1 and 0.5 lb for pound users
    (named unrounded); a target raised to the daily minimum, or no loss below
    it, says so.
