# Body, steps and calculators

Field shapes and paths: `spec/data-model.md`. What is Premium here:
`spec/premium-scope.md` › Charts and Compare.

## Weight log and measurement days

- A quick log is an entry with only `weightKg` (today keeps the current time,
  another day is noon). A measurement day is a step flow: weight, each tracked
  measurement, then front, right, left and back photos. Every step can be
  skipped; the last saves; nothing entered saves nothing.
- Editing runs the flow prefilled. Skipping keeps the stored value (a value
  typed there is dropped); only an emptied field with Next clears one. An
  entry's own measurements stay steps even if no longer tracked. A value left
  as shown keeps its stored metric value exactly.
- The flow loads previous photos itself, so it works when opened first, e.g.
  from a reminder.
- `settings.trackedMeasurements` is stored only once the user chooses; any
  stored list counts as chosen. Until then: chest, waist, hips, both upper
  arms and thighs, plus what body fat needs once the sex is known.
- Limits: weight 30-300 kg, measurements 10-250 cm. Values are typed to one
  decimal in the user's unit, so half a shown step of slack lets the shown
  limits pass (66.1 and 661.4 lb, 3.9 in).
- Saving or deleting an entry sets `profile.weightKg` to the most recent dated
  entry with a weight (calculators and the target use it); with none it is
  left. A weight given elsewhere (onboarding) is logged as a quick weigh-in,
  unless that day already has one.

## Body page

Overview and Compare; Compare is the Measurement summary below.

- Overview's three figures (latest weigh-in, newest body fat, their lean mass)
  change against the measurement day before the newest, counted only for
  values dated after it.
- The chart shows up to three series the user picks: lines (weight, body fat,
  fat mass, lean mass, every measurement) and weekly bars (sets, daily steps
  as the week's average without today's partial day). Each series has its own
  scale. Weight also carries a 7-day rolling mean. The range control shows
  only with entries older than 2 weeks.
- Daily steps show only where the health store can be read. Under "All" they
  go back to the oldest body entry or one year, whichever is older.
- The series choice is device-only (one JSON file per user in app support),
  not in the data model. A new device, or an unreadable file, starts from the
  default: weight, plus body fat once an entry has one.

## Body fat

US Navy, derived and never stored, from an entry's measurements and the
profile's sex and height.

- The waist is measured at its narrowest, the abdomen at the navel, so men
  need `neck` and `abdomen`, women `neck`, `waist` and `hips`. One mapping
  (`navyWaist`), shared with the calculators, says which is the formula's
  waist. Missing or rejected values show none.
- "Measurements to track" has a Body fat box, ticked exactly while all its
  measurements are tracked; nothing is stored. Unticking removes only those
  outside the standard set; if none would change it stays ticked and says to
  untick one.

## Camera orientation

The photo camera holds the screen and the capture in portrait.
`camera_avfoundation` 0.11.1 turns the iPhone 17 family's Center Stage front
camera 90° wrong (flutter/flutter#196204, no fix released), so the app
overrides it with a patched copy in `third_party/camera_avfoundation`:
pristine 0.11.1 minus `example/`, changes marked `PATCH` in
`DefaultCamera.swift`. The patch applies fixed angles relative to the
connection's starting rotation: `RotationCoordinator` follows the physical
orientation and cannot honour the portrait lock.

## Measurement summary

`/progress/body/summary/:id`, opened in place of the flow right after a new
measurement day is saved, never after an edit. The Body page's Compare view is
the same comparison, opened for a day at `/progress/body?compare=<id>`;
without a link it shows the newest measurement day that has an earlier one.

- A measurement day has measurements or photos; a quick weight log is none.
- The baseline is the previous measurement day, the oldest, or one the user
  picks; a picked day that is deleted or moved after the entry falls back to
  the previous.
- Body fat, fat mass and lean mass use each day's own weight; otherwise a
  notice says what is missing.
- The target's date is estimated at the rate between the two days, and only
  when not reached (within 0.05 kg), the days are at least 7 days apart, the
  weight moved toward the target and the date is within 2 years. Otherwise the
  distance, or reached. Hidden without a target weight or that day's weight.
- Photos missing on the device are fetched from the backup once per screen.

## Photos

Private app storage plus a Cloud Storage backup, for guests too; never the
gallery or the device's own backups. Android's
`res/xml/data_extraction_rules.xml` and `backup_rules.xml` exclude
`files/users/` and `files/body_photo_backup.json`; iOS sets
`isExcludedFromBackup` on the photos' folder (channel
`getworkout/backup_exclusion` in `AppDelegate.swift`).

- Taking: `forge_camera`'s ghost camera shows the previous photo of the pose
  over the preview. Photos are stored shrunk, upright and without metadata
  (location). The camera's own file is removed once stored, on retake or skip,
  and when the flow is left. A photo can be retaken, not removed alone.
- A retake is a new path (the revision in the name), so every device sees that
  its copy is stale.
- Saving is one change: photos stored, then the entry written, then uploads
  queued. A failure removes what that attempt stored; a retry reuses the
  flow's entry id. Replaced photos, and a deleted entry's, are removed only
  once the server confirms the write; a refused save removes its new photos
  instead.
- The backup queue is `body_photo_backup.json`. An unreadable file is renamed
  `.unreadable-<time>`, never overwritten. Work is for whoever is signed in,
  checked before each task, and nothing uploads or fetches while signed out.
  Failures stay queued and retry at start, sign-in, resume and the next queued
  change. Each snapshot of the entries queues photos they name that the queue
  does not know.
- Account deletion stops the backup and drops the queue before `deleteAccount`
  runs, so no upload lands after the server deleted the files; it resumes if
  the deletion did not happen. A guest who is left (signed out, or replaced by
  signing in to an existing account) can never return, so their photos and
  queue are removed from the device then.
- Orphans: on every sign-in, once the server has answered, device photos that
  no entry names, the queue does not know and that are older than ten minutes
  are removed. The query must stay unlimited and include unsent writes, or old
  entries' photos would count as orphans.

## Steps

Read-only from Apple Health or Health Connect through `forge_health`; never
stored. The fake store runs only in debug and profile builds on platforms
other than iOS and Android.

- The Steps page reads the last 30 days in one call; it reloads on resume and
  pull and never polls. A failed refresh keeps the steps and says so.
- Access: unless granted, a one-screen explanation comes first and the system
  is asked only after "Allow access". That the user was asked is a device
  marker file, because HealthKit never says. An Android refusal offers opening
  Health Connect and asking again; a missing Health Connect offers its store
  page. On iOS a month of zeros shows a hint to allow access in Settings,
  never a denial.
- The daily average and goal days cover the chart's days before today.
- Goal: `settings.stepGoal`, default 10,000, 1,000-50,000 in steps of 100.
  Each change saves at once; the row counts from the last pick until its write
  returns, so quick taps all count.

## Calculators

**Calculators start from what the app knows**: one read of the profile and the
body entries on open.

- Sex, age (current year minus birth year) and height come from the profile;
  weight from the newest dated entry with one, else the profile; neck, waist,
  abdomen and hips each from the newest entry that has it, possibly different
  days; body fat (BMI/FFMI) by US Navy from those; activity from `daysPerWeek`
  (2 light, 3-5 moderate, 6 active). 1RM and the macros' calories stay empty:
  there is no single source.
- A body-log value shows its measured date (body fat: the oldest of its
  circumferences'); profile values show none.
- Known values are starting values only, never written back. A late one fills
  only inputs the user has not changed. An unreadable source adds nothing.
- The body fat calculator shows the selected sex's waist measurement, none
  while the sex is unknown.
- 1RM takes 1-100 reps, so a set above 12 reaches its own message.
- Plates: units, bar and plates from the settings. EZ and trap bars have their
  own weights, defaulting by unit (EZ 10 kg or 25 lb, trap 25 kg or 55 lb)
  until customised. The workout's plate breakdown uses the bar of the
  exercise's equipment (barbell, then trap, then EZ).
- Calories: daily need is maintenance, with lose, keep and gain rows at 7,700
  kcal per kg: 0.5 and 0.25 kg a week, or 1 and 0.5 lb for pound users. A
  target raised to the daily minimum, or no loss below it, says so.
