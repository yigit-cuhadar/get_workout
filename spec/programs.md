# Programs


- **Programs**: limits are in `Program` (`program.dart`), checked by
  `validateProgram`; lengths count UTF-16 code
  units in fields and validation. Firestore rules validate top-level
  fields only (`name`, `days` count, `origin`); the app validates days and
  items. Items whose exercise's logging type changed are fitted to the new
  type when the builder loads them, and the user is told. The builder's
  form waits (its skeleton, no Save) while an item's exercise is not known
  to exist or not — a custom one whose stream has not delivered — rather
  than drawing the item as gone.
- **Programs tab**: the active program first, with this week's days by
  date, each done, missed, next or planned. Weeks count from the start
  date, as the length does (`ProgramSchedule.week`); a program that ran its
  length shows as finished. The tab starts nothing and has no missed-day
  choices: Today's workout card starts the day and answers a missed one,
  another day than the next starts from the program page, an empty
  workout starts on Today. The entries to ready-made programs, the
  generator (locked without premium) and the builder are the same with or
  without programs. The weekly sets card is only on the program page; for
  the active program it counts each day as many times as the schedule has
  it (none for a day on no weekday) and says so, any other program each
  day once.
- **Program page**: the menu has Edit, Duplicate and Delete; the page
  starts the program, or changes its days and stops it, or shows the
  premium lock (Start locked; an active locked copy can still be stopped).
  Each day can be started from its card (premium gate for a locked copy).
  While active, the page warns when schedule and days do not match; not
  once finished. Which days are open is view state, never stored: the next
  day while active, the first day otherwise; recomputed when days change
  (an edit may move them), and the next day opens once it moves on (e.g.
  on Start). Each program id gets its own page (keyed in the router), so a
  copy opened from Duplicate never acts on the original. "Add to program"
  on an exercise without programs opens the builder: inside the Programs
  or Exercises tab it is pushed above the exercise in that tab and saving
  or leaving returns there; from a workout or the history it opens in the
  Programs tab. In the builder, + Day selects the new day and opens its
  Rename dialog; opening the builder or switching days never takes focus.
- **Training days**: Start program, Run it again, Change days and "Start
  this program" open one Training days sheet with two modes. Custom: each
  day gets its weekdays; a weekday holds one day, so picking a weekday
  another day holds moves it; Save is off while no weekday is picked.
  Simple: the user picks exactly as many weekdays as the program has days;
  Save is on only at that count, and at it an unpicked weekday does
  nothing while a picked one turns off; days go onto picked weekdays in
  the user's week order, first day on the earliest
  (`ProgramSchedule.inWeekOrder`). The sheet opens Simple when the schedule
  is exactly that (`isInWeekOrder`) or empty, else Custom. Starting
  suggests one weekday per day spread over the week, days in turn, so it
  opens Simple (except a 7-day program in a Sunday-first week, whose
  ISO-ordered suggestion opens Custom). Simple to Custom carries picks
  over in week order (too few leave the last days on no weekday); if
  nothing was picked since Simple opened, Custom returns as it was. Custom
  to Simple keeps the weekdays when each day is on exactly one
  (`hasEachDayOnce`, put in week order on Save), else starts with none.
- **Schedule**: `activeProgram.nextDate` is a `YYYY-MM-DD` string (same
  date in every time zone); `startedAt` is a device-clock timestamp
  because starting must work offline. Every training weekday does the
  fixed day `activeProgram.schedule` gives it, every week (e.g. a 2-day
  A/B program on Mon A, Tue B, Thu A, Fri B); a day may be on several
  weekdays or none. The next day (`nextDayIndex` on `nextDate`) comes
  first; finishing a day plans the first training weekday after it with
  that weekday's day, whichever day was done. A day moved to another date
  (Do it today, Move, the calendar's move) keeps its own day there,
  replacing that date's own day for that time; later weekdays do their own
  days again. Moved earlier in its week with the calendar's move, it takes
  its own date along: Thursday's A moved to Wednesday leaves Thursday a
  rest day this week (`activeProgram.movedFrom`, cleared once the next day
  is planned anew). Moved later, training weekdays in between are left
  out. A missed next day stays next until the user does it today, moves it
  to the next training weekday or skips it (the first training weekday
  from today then does its own day); meanwhile it is planned on the first
  training weekday from today and the week plan shows it once, on its
  date, as missed. Starting a program plans the first training weekday
  from today with its day (so mid-week starts are not always day 1); when
  that is today and that day was already done today (a workout of that
  program and day started today) it counts as done and the next training
  weekday comes next. Changing training days replans the next day from
  today (from tomorrow when it was planned after today, as today's day may
  be done). A schedule naming days the program no longer has maps them
  modulo the day count and the program page asks to change the training
  days. A program with a length ends that many weeks after its start date.
- **Catalogue rules** (`lib/features/programs/domain/catalogue_rules.dart`):
  every catalogue program must pass the app's `validateProgram`, and its
  session lengths are the app's `estimateDay`. On top: every exercise fits
  the program's equipment profile (via `equipment` or an alternative set)
  and is at most one level above the program; `equipment[]` is computed
  from the exercises' primary equipment; live programs are exactly 6 free
  and 23 premium. Weekly sets per major muscle are warned about outside a
  per-level band (in the file), narrower than the volume screen's 10-20
  reference, as it says what one level should prescribe. Focus and equipment-limited
  programs miss a band on purpose and say so in their summary.
- **Catalogue in the app**: clients read the whole `programs` collection,
  every status, and keep live cards on device by `order` (no composite
  index; offline from cache after the first load). A premium program's
  days are read only once the user is known to have premium; days the
  rules refuse to a premium user show as unlocking and are re-read after
  2, 4 and 8 s, then on Retry (the entitlement may not have reached the
  server); a refused free program is a failure. Days read under an earlier
  premium status are dropped, and a page updates by itself once the
  paywall grants premium. A locked premium program still lists its days.
  "Start this program" waits for the exercise library and the user's
  programs, and is blocked with a message when a day uses an exercise no
  longer in the library (copying without it would change the program).
  After the copy offer, replace confirmation and Training days sheet it
  copies into `users/{uid}/programs` (`origin: catalog`, `sourceId`,
  `premium` for a premium one) through the builder's validation, starts
  and opens the copy; an existing copy of the same `sourceId` is offered
  first. Duplicate copies the same way and opens the builder on the copy.
  An exercise opened from a ready-made program opens its alternatives and
  variations inside the Programs tab. "Only my equipment": a program fits
  when the user owns all its primary `equipment` or all of its equipment
  profile (unknown code or missing list is not owned); while their
  equipment is unknown the filter filters nothing.
- **Recommended for you** (`recommendPrograms`):
  - Equipment type (`EquipmentProfile.typeOf`): the preset equal to the
    owned equipment, else the most similar (shared over union, bodyweight
    left out, so a much bigger preset scores low too); ties to the smaller
    preset, then enum order; nothing shared or owned is bodyweight.
  - Never recommended: `equipmentProfile` not that type (more or less
    alike); level more than one step away (beginner and advanced never
    meet); days per week more than one away. An unknown answer (old
    profiles) skips its elimination and scores 0.
  - Score: goal 3 same, 1 related (build muscle ↔ get stronger, lose fat ↔
    general fitness); level 2 same, 1 one below the user's, 0 one above;
    days 2 same, 1 one off.
  - Ranked by score alone (no free/premium split), ties in catalogue
    order, at most 3.
  - The match line names only exact matches (goal, level, days) and the
    equipment whenever known.
  - Derived from profile and equipment, so any change to them changes the
    list.
  After onboarding the best recommendation is offered, premium or not;
  with none, or the catalogue offline, onboarding lands on Today, as does
  signing in from onboarding to an already onboarded account.
- **Ready-made programs page**: search by name and filters Only my
  equipment, Level, Days per week, Goal, Equipment; while equipment is
  unknown, Only my equipment opens the filters sheet, which says why. On
  every open the Equipment filter is set to the user's equipment type
  alone, replacing last visit's filters; while equipment is unknown it is
  set once known unless the user changed a filter first; never on the
  onboarding suggestion. It is a normal filter (counts among filters on,
  each value one; Clear removes it). With no search and no filter but
  that default (or none), the page shows the active copy, then Recommended
  for you (up to 3; the active program's source excluded and replaced by
  the next best; no section when empty), then the rest in catalogue order
  without repeats. A search or any other filter hides the active copy, the
  section and the count, and lists every match. A row is marked as
  fitting by `TrainingProfile.suits` (goal, level, days), or as Premium
  while locked.
- **Copies of premium programs**: marked `premium: true`, kept through
  edits and duplicates. Without premium it stays visible and readable but
  cannot be started, rescheduled or trained; an active one shows as locked
  and is not stopped, so it resumes when premium returns. While premium
  status is unknown these actions wait. `programAccess` is the one check,
  also for starting a workout from it (Today's card, calendar, a day on
  the program page): locked opens the paywall and starts only if premium
  was bought; `ActiveWorkoutCubit` refuses it too. A workout in progress
  from it can always be finished; free workouts are never gated. The gate
  is client-side only: the copy is in the user's own collection and rules
  only check `premium` is a boolean.
- **Program generator**:
  - Decisions: every rule is editable in the admin panel, with a
    simulator; the entry stays on the Programs tab, Premium only;
    onboarding keeps suggesting a ready-made program; a generated program
    is one repeating week, saved as `origin: generated`, never `premium`;
    progression stays the workout's hint.
  - Questions: goal, level, days per week (2-6) and equipment from the
    profile, then session length, focus areas (up to `focus.max`, may be
    none), areas to leave out (up to `skip.max`, may be none), sensitive
    areas (any number, may be none), equipment style, split ("Let the app
    choose" first). No leave-out question for exercises: one is swapped or
    removed on the preview. Equipment style shows only when the equipment
    has both a machine kind (machine, cable, Smith machine) and a
    free-weight kind (barbell, EZ bar, trap bar, dumbbell, kettlebell),
    else it is `any`; split shows only when more than one split fits days,
    level and goal.
  - The app (`lib/features/generator`): the entry shows for everyone,
    locked without premium. Questions load `generator/options` first;
    offline, nothing published and failure each say so, with Retry. The
    four profile answers are prefilled from profile and owned equipment; a
    changed answer counts for this program only. Session length starts at
    60 minutes when offered, else the middle option. A page that stops
    applying while on screen (options change) gives way to the nearest one
    before it.
  - Area pickers: the body model paints and picks with the options' area
    maps (`focusAreas` on focus, `skipAreas` on leave-out); a muscle tap
    picks the first area (vocabulary order) of that map holding it, a
    muscle in none does nothing. Without the maps (older options document)
    only the list is offered. A focus area cannot be left out; picking a
    left-out area as focus takes it out. Maxima: `maxFocusAreas`,
    `maxSkipAreas`.
  - Preview: calls `generateProgram` with the answers, seed 0 and the
    app's language. The first program's failures fill the page: offline;
    not premium (re-asked after 2, 4 and 8 s, as the entitlement may lag,
    then a message with Retry); no template or no exercises (back to the
    questions); no rules; anything else a failure with Retry. Regenerate
    sends the next seed and the kept items per day; a failure (after the
    same premium retries) leaves the program on screen and says so. Kept
    items are sent only as the server takes them; their target weights,
    which the server does not take, are put back on the same exercise of
    the same day. An edited item enters the program only once valid.
    Weekly sets are counted by the app; the uncovered notice shows the
    server's `uncovered`, and after any edit the `targeted` muscles no
    exercise of the week works as a main muscle. Save stores the program
    with the server's day names and `lengthWeeks` and opens it; every
    returned program logs `program_generate` (goal, days).
  - Engine (`functions/src/generator/engine.ts`, commented step by step;
    pure: same answers, rules, exercises, seed and kept items give the same
    program): picks the highest-priority template fitting days, level and
    goal (none: typed refusal `no-template`); candidates are live, doable
    with the equipment, at most one level above the user, tier not
    `never`, no marked stress area, no main muscle of a left-out area
    (those muscles get no target). A day with no candidate for any
    priority 1 slot gives its place to the template's other days in turn,
    numbered ("Upper A 2"); none left is `no-exercises`. A `fallback`
    exercise only fills a priority 1 slot; two of one family on a day only
    when nothing else fits; slots sharing a `key` take one exercise. Doses
    come from `dosing` by goal, role and logging type; sets go to the
    muscle furthest below its weekly target (1 per main, 0.5 per secondary,
    as the app counts) within caps and the session. Day time is the app's
    `estimateDay` rebuilt in TypeScript, held to the Dart one by
    `test/fixtures/estimate_vectors.json`, plus set-up time per exercise.
    A short session drops the last non-focus priority 1 slots down to
    three exercises. Focus muscles get higher target and cap, one priority
    higher, sets before priority 2, first inside a role. Grouping never
    joins two with the same first main muscle. Kept items keep exercise,
    sets and reps even past the session. A day never exceeds 20 items (the
    app's limit). The result names `uncovered` muscles; `explain` adds each
    item's slot, score parts and next best candidates.
  - Exercise data: `generatorTier` (staple, standard, fallback, never) and
    `stressAreas` on exercises, edited in the admin panel; optional in the
    content rules; unrated counts as standard.
  - Rules: one versioned document (`generator/rules`, Data model), edited
    and published from the admin panel. The validator lives only in the
    function (`functions/src/generator/rules.ts`): the content tools check
    the seed `content/generator/rules.json` through the built
    `functions/lib/generator/cli.js` (Node; a problem refuses the import).
    The import writes the seed as version 1 (rules, their version copy and
    `generator/options`, each only if absent) when the project has no
    rules; after that the panel owns them. The seed follows the panel's
    edits on prod (focus areas: `front_delt` on shoulders, `trap` on back,
    2026-11-23); dev's version 6 (2026-12-12) brought dev to the same.
  - Engine codes are in `functions/src/generator/vocabulary.ts`; a Dart
    test holds them equal to `vocabulary.dart`.
  - Seed rules, known gaps (rules version 1): 69 of the 140 standard
    answers leave a target muscle without direct work and 83 a day under
    half the session; the intermediate Upper/Lower gives glutes 21 sets,
    above the 20 band. Exercise ratings and seed rules are a first pass.
- **Program progress**: doing another day of the active program shows it
  as done but leaves the schedule. Done days are read from workouts by
  date only (no composite index).
- **Add to program**: appends the exercise with default targets to a day
  of one of the user's programs through the program's validation; a full
  day cannot be picked; without programs it offers to create one.
- **Save as program**: on a free workout's summary only (a program day's
  summary offers saving changes to the day, see Workout › Workout
  summary). The workout becomes a one-day program: working sets, the rep
  range done or longest duration, heaviest weight (least assistance) as
  target, the exercise's default rest (90 s for custom). Exercises no
  longer in the library are left out; an invalid result (over 20
  exercises) is refused.
