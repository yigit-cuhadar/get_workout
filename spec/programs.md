# Programs

Fields and limits: `spec/data-model.md` › Per user. The limit of 3 for free
users: `spec/premium-scope.md` › Program limit.

## Programs tab

- The active program first, with this week's days by date. Weeks count from
  the start date, as the length does (`ProgramSchedule.week`); a program that
  ran its length shows as finished.
- The tab starts nothing: Today's workout card starts the day and answers a
  missed one, another day than the next starts from the program page, an empty
  workout on Today.
- The weekly sets card is only on the program page. For the active program it
  counts each day as many times as the schedule has it, and says so; for any
  other, each day once.

## Program page

- Start is locked for a premium copy without Premium; an active locked copy
  can still be stopped. Each day can be started from its card.
- While active and not finished, the page warns when schedule and days do not
  match.
- Which days are open is view state, never stored: the next day while active,
  else the first.
- Each program id gets its own page (keyed in the router), so a copy opened
  from Duplicate never acts on the original.

## Builder

- Limits are checked by `validateProgram` (`Program` in `program.dart`);
  lengths count UTF-16 code units. The rules validate only top-level fields;
  the app validates days and items.
- Items whose exercise's logging type changed are fitted to the new type on
  load, and the user is told. An exercise no longer there shows as gone.
- The form waits (its skeleton, no Save) while an item's exercise is not yet
  known to exist or not, as for a custom one whose stream has not delivered,
  rather than drawing it as gone.
- "Add to program" on an exercise appends it with default targets to a day of
  one of the user's programs; a full day cannot be picked. Without programs it
  opens the builder: above the exercise in the Programs or Exercises tab,
  where saving or leaving returns, else in the Programs tab.

## Training days

Start program, Run it again, Change days and "Start this program" open one
sheet with two modes.

- Custom: each day gets its weekdays; a weekday holds one day, so picking one
  another day holds moves it.
- Simple: the user picks exactly as many weekdays as the program has days.
  Days go onto them in the user's week order, the first on the earliest
  (`ProgramSchedule.inWeekOrder`).
- It opens Simple when the schedule is exactly that (`isInWeekOrder`) or
  empty, else Custom. A 7-day program in a Sunday-first week opens Custom, as
  its suggestion is in ISO order.
- Simple to Custom carries picks over; if nothing was picked since Simple
  opened, Custom returns as it was. Custom to Simple keeps the weekdays when
  each day is on exactly one, else starts with none.

## Schedule

`activeProgram` (`spec/data-model.md` › Per user). `nextDate` is a
`YYYY-MM-DD` string, the same date in every time zone; `startedAt` is
device-clock, because starting must work offline.

- Every training weekday does the fixed day `schedule` gives it, every week.
  The next day comes first; finishing a day plans the first training weekday
  after it with that weekday's day, whichever day was done.
- A day moved to another date keeps its own day there, replacing that date's
  own day for that time; later weekdays do their own days again. Moved earlier
  in its week, it takes its own date along: Thursday's A moved to Wednesday
  leaves Thursday a rest day this week (`movedFrom`). Moved later, the
  training weekdays in between are left out.
- A missed next day stays next until the user does it today, moves it to the
  next training weekday or skips it. Meanwhile it is planned on the first
  training weekday from today, and the week plan shows it once, on its date,
  as missed.
- Starting a program plans the first training weekday from today with its day,
  so a mid-week start is not always day 1. If that day was already done today
  it counts as done and the next one comes next.
- Changing training days replans the next day from today, or from tomorrow
  when it was planned after today, as today's day may be done.
- A schedule naming days the program no longer has maps them modulo the day
  count, and the program page asks to change the training days.
- Doing another day of the active program shows it as done but leaves the
  schedule. Done days are read from workouts by date only (no composite
  index).

## Catalogue rules

`lib/features/programs/domain/catalogue_rules.dart`. Every catalogue program
passes the app's `validateProgram`, and its session lengths are the app's
`estimateDay`.

- Every exercise fits the program's equipment profile and is at most one level
  above the program.
- Live programs are exactly 6 free and 23 premium.
- Weekly sets per major muscle are warned about outside a per-level band,
  narrower than the volume page's 10-20, as it says what one level should
  prescribe. Focus and equipment-limited programs miss a band on purpose and
  say so in their summary.

## Catalogue in the app

- Clients read the whole `programs` collection, every status, and keep live
  cards on the device by `order`: no composite index, and offline from the
  cache after the first load.
- A premium program's days are read only once the user is known to have
  Premium. Days the rules refuse to a premium user show as unlocking and are
  read again after 2, 4 and 8 s, then on Retry, as the entitlement may not
  have reached the server. A refused free program is a failure. Days read
  under an earlier Premium status are dropped.
- "Start this program" waits for the exercise library and the user's programs,
  and is blocked with a message when a day uses an exercise no longer in the
  library: copying without it would change the program. It copies into
  `users/{uid}/programs`, starts and opens the copy; an existing copy of the
  same `sourceId` is offered first. Duplicate copies the same way and opens
  the builder.
- "Only my equipment": a program fits when the user owns all its `equipment`
  or all of its equipment profile (unknown code or missing list is not owned).
  While their equipment is unknown it filters nothing.

## Recommended for you

`recommendPrograms`, derived from profile and equipment, so any change to them
changes the list.

- Equipment type (`EquipmentProfile.typeOf`): the preset equal to the owned
  equipment, else the most similar (shared over union, without bodyweight);
  ties go to the smaller preset, then enum order; nothing shared is
  bodyweight.
- Never recommended: another equipment type; a level more than one step away;
  days per week more than one away. An unknown answer skips its elimination
  and scores 0.
- Score: goal 3 the same, 1 related (build muscle and get stronger, lose fat
  and general fitness); level 2 the same, 1 one below the user's, 0 one above;
  days 2 the same, 1 one off. Ranked by score alone, with no free or premium
  split, ties in catalogue order, at most 3.
- The match line names only exact matches, and the equipment whenever known.
- After onboarding the best one is offered, premium or not; with none, or the
  catalogue offline, onboarding lands on Today, as does signing in from
  onboarding to an already onboarded account.

## Ready-made programs page

- On every open the Equipment filter is set to the user's equipment type
  alone, replacing the last visit's filters; while equipment is unknown it is
  set once known, unless the user changed a filter first. Never on the
  onboarding suggestion. It is a normal filter: counted, and removed by Clear.
- With no search and no filter but that one, the page shows the active copy,
  then Recommended for you (the active program's source replaced by the next
  best), then the rest in catalogue order without repeats. A search or any
  other filter shows only the matches.
- A row is marked as fitting by `TrainingProfile.suits` (goal, level, days).

## Copies of premium programs

Marked `premium: true`, kept through edits and duplicates.

- Without Premium a copy stays readable but cannot be started, rescheduled or
  trained. An active one shows as locked and is not stopped, so it resumes
  when Premium returns. While Premium is unknown these actions wait.
- `programAccess` is the one check, also for starting a workout from Today,
  the calendar or the program page; `ActiveWorkoutCubit` refuses a locked one
  too. A workout in progress can always be finished; free workouts are never
  gated.
- The gate is client-side only: the copy is in the user's own collection.

## Save as program

On a free workout's summary only; a program day's offers saving changes to the
day (`spec/workout.md` › Workout summary). The workout becomes a one-day
program: working sets, the rep range done or the longest duration, the
heaviest weight (least assistance) as target, the exercise's default rest (90
s for a custom one). Exercises no longer in the library are left out; an
invalid result (over 20 exercises) is refused.

## Program generator

Premium only, entered from the Programs tab; onboarding keeps suggesting a
ready-made program. Every rule is edited in the admin panel, with a simulator
(`spec/admin-panel.md` › Generator). A generated program is one repeating week
saved as `origin: generated`, never `premium`.

**Questions**

- Goal, level, days per week (2-6) and equipment from the profile, then
  session length (60 minutes when offered, else the middle option), focus
  areas, areas to leave out, sensitive areas, equipment style and split. A
  changed profile answer counts for this program only. No leave-out question
  for exercises: one is swapped or removed on the preview.
- Equipment style shows only when the equipment has both a machine kind
  (machine, cable, Smith machine) and a free-weight kind; split only when more
  than one split fits days, level and goal.
- Questions load `generator/options` first; offline, nothing published and
  failure each say so, with Retry. A page that stops applying while on screen
  gives way to the nearest one before it.
- The area pickers paint and pick with the options' area maps: a muscle tap
  picks the first area (vocabulary order) holding it. Without the maps only
  the list is offered. A focus area cannot be left out; picking a left-out
  area as focus takes it out of the left-out ones.

**Preview**

- `generateProgram` runs with the answers, seed 0 and the app's language. Not
  premium is asked again after 2, 4 and 8 s, as the entitlement may lag.
  Regenerate sends the next seed and the kept items; a failure leaves the
  program on screen.
- Kept items' target weights, which the server does not take, are put back on
  the same exercise of the same day.
- The uncovered notice shows the server's `uncovered`, and after an edit the
  `targeted` muscles no exercise of the week works as a main muscle.
- Save stores the server's day names and `lengthWeeks`.

**Engine** (`functions/src/generator/engine.ts`, commented step by step).
Pure: the same answers, rules, exercises, seed and kept items give the same
program.

- Candidates are live, doable with the equipment, at most one level above the
  user, tier not `never`, without a marked stress area or a main muscle of a
  left-out area.
- A day with no candidate for any priority 1 slot gives its place to the
  template's other days; none left is `no-exercises`, no fitting template
  `no-template`.
- Day time is the app's `estimateDay` rebuilt in TypeScript, held to the Dart
  one by `test/fixtures/estimate_vectors.json`, plus set-up time per exercise.
  Sets count 1 per main and 0.5 per secondary muscle, as in the app.
- Kept items keep exercise, sets and reps even past the session. A day never
  exceeds 20 items.

**Exercise data**: `generatorTier` and `stressAreas`, edited in the admin
panel; an unrated exercise counts as `standard`. Codes are in
`functions/src/generator/vocabulary.ts`; a Dart test holds them equal to
`vocabulary.dart`.

**Rules**: one versioned document (`spec/data-model.md` › Server-written).

- The validator lives only in the function
  (`functions/src/generator/rules.ts`); the content tools check the seed
  `content/generator/rules.json` through the built
  `functions/lib/generator/cli.js` (Node), and a problem refuses the import.
- The import writes the seed as version 1 only when the project has no rules;
  after that the panel owns them, and the seed follows the panel's edits on
  prod.
- Known gaps of the seed rules: 69 of the 140 standard answers leave a target
  muscle without direct work and 83 a day under half the session; the
  intermediate Upper/Lower gives glutes 21 sets, above the 20 band. Exercise
  ratings and seed rules are a first pass.
