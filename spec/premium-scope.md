# Premium scope


Decided 2026-12-01 for Group 16; looks in
`design/canvas/premium-and-ideas.html` (rows named in brackets). All built.

- **Lock looks**: the plate breakdown's lock is a plain row, "Plates per
  side" with a lock and Premium (P2 C). Every other locked content is the
  user's real content blurred, with a line saying what it is and Get
  Premium (P2 B). A tap opens the paywall. Locks follow the premium gate:
  unknown never locks. What a locked thing is stays readable: a card's or
  chart's title sits outside the blur, and every blur uses the one standard
  overlay (LockedContent's title, detail and Get Premium button); a chart
  blurs only its plot (`plotWrapper`), its figure left out while locked
  (L1, L2); muscle rows keep their one blur (L3 B).
- **Charts**: Strength and Body ranges beyond 2 weeks are locked; picking
  one shows that range's chart locked (P6 A); the picked segment drops its
  lock icon so its label fits. Cardio's 12-week chart and the Steps page's
  30 days stay free (P5), as do records and every history list (Strength's
  sessions follow the picked range for everyone). Body series other than
  weight and body fat show the Premium tag and open the paywall; a lapsed
  user's locked choice is not drawn, and toggling while free drops it.
- **Sets per muscle**: wherever they are listed (Weekly volume, a program's
  weekly sets, the muscle sheet) the three most trained muscles are open,
  the rest locked (P7 A), counted over every muscle (a program card shows
  its major muscles, locking those outside the open three); a locked
  muscle's sheet hides its sets and exercises. Fewer than four trained
  muscles lock nothing. The 12-week trend, on the page and in the muscle
  sheet, is locked. The model, the week switch and the Progress card stay
  free. Bars are two-toned: main sets dark, half the assisting sets light,
  so the length is still the counted total (I7 A); the row says "7 sets ·
  3 main + 8 assisting (½)" and a Main / "Assisting, counted half" key sits
  under the list, so the figures add up for the reader. The
  Progress card keeps single bars.
- **Program limit**: every saved program counts (own, ready-made copy,
  saved from a workout, duplicate; P3 A). At 3, creating, starting a
  ready-made program not yet copied, Duplicate and Save as program open
  the paywall (`programLimited` in `programs/domain/program_limit.dart`).
  A free user's New program row says "{n} of 3 programs". A user over 3
  (Premium lapsed) keeps and trains them all, sees a notice, and adds none
  until under 3 (P4 A). Rules cannot count, so the app checks, counting
  Firestore's cache, as for custom exercises.
- **Compare**: against the previous measurement day is free (P8 A). First
  stays selectable and shows the whole comparison (values, photos, target)
  locked; Other date opens the paywall at once. The measurement summary's
  picker does the same; its default comparison with the previous day stays
  free. While locked, the picker sits above the comparison so it stays
  outside the blur.
- **Plates in the workout** (Premium): for barbell, EZ and trap bar
  exercises a one-side bar strip with "per side" and the plates sits under
  the set panel's values (P1 A); its arrow collapses it to a "Plates" row
  (P1b B), kept in settings so it follows the account; Bar and plates has
  a "Plates in the workout" switch that hides it, the free placeholder
  too. A tap opens a plates sheet for that weight; below the bar it says
  so; when the plates cannot make it, the closest. Unknown shows neither.
- **Calculators**: one page gate over the hub and every calculator
  (Today's row only navigates and keeps its Premium tag): a free user gets
  the paywall over the page and goes to Today unless they bought or the
  page is no longer current.
- **Warm-ups**: Advanced (stored code `custom`) shows the Premium tag at the
  row's end; a lapsed user keeps their Advanced warm-ups and sees their
  sets blurred under a sharp "Advanced sets" title, "Editing your sets is
  Premium" (W1). The page is one grouped card of the five schemes (name,
  then what it adds), a preview of the chosen preset and, for Advanced, a
  row per set with percent and reps steppers.
- **Strength card**: "Automatic" (default) picks, among exercises with an
  e1RM trained in the last 8 weeks, the catalogue's most popular (F3 A);
  none in 8 weeks → the most recently trained. A chip in the card's title
  row opens the list to pick another (`settings.strengthCardExerciseId`,
  absent = automatic); a pick not trained in 8 weeks shows Automatic until
  trained again.
- **Smart progression** (Premium): `settings` Progression Off / Suggest
  (default) / Auto-fill, a described sheet like Effort (D3). Suggest shows
  today's target, why, and a step chip; Use fills the undone working sets;
  Auto-fill fills them and the card offers Undo. Rules, per exercise,
  from its last workout's working sets: every set at the top of the rep
  range and no Max or Failed effort → one step up, reps back to the
  range's bottom; not at the top → same weight, one more rep on sets below
  the top; two workouts in a row below the range or Failed → same; a
  third → 10 % less, rounded to the step, never below one step: a weight
  the step cannot lighten holds instead, so a target is never no weight at
  all. Timed sets add 5 s, bodyweight
  reps one rep; no range → last time's reps are the target. Step, first
  found: the user's pick for that exercise (the chip's sheet, stored per
  exercise in Firestore, I3 A), the smallest weight change in the user's
  own log of that exercise (on the 0.25 kg or half-pound grid), its
  `incrementKg`, its equipment's default (kg: bars, Smith, cable 2.5,
  dumbbell 2, machine 5, kettlebell 4; lb: 5, machine 10). Picks live in
  `users/{uid}.progressionSteps.<exerciseId>` (kg), next to `settings`; a
  stats history point carries `failed` when a working set was Failed, so
  earlier workouts count as misses; a run counts only at the same weight.
  Use, Not today, Undo and the free card's ✕ are kept in the local workout
  file. Unknown Premium behaves as Premium. Free users: where a target would be ready, a "Today's target is ready"
  Premium card; ✕ hides it on every exercise for the rest of that
  workout, it returns in the next (I4b A). The old free hint goes.
- **Recovery map** (Premium): a Today card with the front and back model
  coloured ready, recovering or tired (N1 A); a tap opens Today ›
  Recovery (`/today/recovery`): the rotatable model with Front / Back and
  the key, then every muscle by state with its ready-in; a tap on a muscle
  opens nothing. Each working set adds
  fatigue 1 to each main and 0.5 to each assisting muscle, ×1.2 at Max or
  Failed and ×0.7 at Easy; large muscles (chest, lats, quads, hamstrings,
  glutes) recover in 72 h, the rest in 48 h; tired at 4 or more,
  recovering at 1 or more, ready below. A finished workout's sets count
  at its end, the workout in progress at now. Free users see the models
  blurred behind the lock, the key and a line naming no muscle on the card,
  and the model alone on the page (no list); the card opens the page for
  everyone. Unknown shows the title only. Lives in `lib/features/recovery/`.
- **Timed sets** (free): duration types get a stopwatch in the set panel
  after a 3 s lead-in, with Pause and Stop; Stop writes the time and logs
  the set, then rest starts; goal and last time stay in the set's head.
  Unilateral: right, 5 s switch, left. The Live Activity shows it counting
  with Pause and Stop (iOS 17+, as the rest buttons); a press applies at
  its press time (Forge `LiveActivityPress.at`), even when the app handles
  it later. Android's notification shows the time without buttons (I5 B,
  I6 A, D4). Unilateral logs the shorter side. Stop before a second is
  counted logs nothing: it ends a stopwatch with no side measured yet, and
  is ignored in the switch, so a second press cannot throw the right side
  away. The goal signals once per
  side, never for a goal passed while hidden. The stopwatch is kept in
  the local workout file, capped at the set's duration limit, and ends when
  its exercise is swapped or moved.
- **Exercise thumbnails** (free): `tool/thumbnails/render_thumbnails_test.dart`
  renders every approved recipe on both bodies into
  `assets/exercise_thumbnails/` (workflow/animations.md says when); the
  row shows the profile body's file, the dumbbell square without one.
- **Rest Live Activity** (built): the next set on the left, the countdown large on
  the right, the bar and −15 s / +15 s / Skip under, so the card stays
  under iOS's 160 pt (it was ~204 pt and was cut at top and bottom; F1 B).
