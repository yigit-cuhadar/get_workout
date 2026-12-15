# Premium scope

What is Premium and how each lock behaves. Buying it:
`spec/subscription-and-paywall.md`.

## Lock looks

- An unknown Premium status never locks.
- Locked content is the user's real content blurred, with a line saying what
  it is and Get Premium (`LockedContent`, the only overlay); a tap opens the
  paywall. What the thing is stays readable: titles sit outside the blur, and
  a chart blurs only its plot, with its figure left out.

## Charts

- Strength and Body ranges beyond 2 weeks are locked; picking one shows that
  range's chart locked. Strength's sessions follow the picked range for
  everyone.
- Free on purpose: Cardio's 12-week chart, the Steps page's 30 days, records
  and every history list.
- Body series other than weight and body fat open the paywall. A lapsed user's
  locked choice is not drawn, and toggling while free drops it.

## Sets per muscle

- Wherever they are listed (Weekly volume, a program's weekly sets, the muscle
  sheet) the three most trained muscles are open and the rest locked, counted
  over every muscle. Fewer than four trained muscles lock nothing. A locked
  muscle's sheet hides its sets and exercises.
- The 12-week trend is locked, on the page and in the muscle sheet. The model,
  the week switch and the Progress card stay free.
- Bars are two-toned, main sets and half the assisting sets, so the length is
  still the counted total; the row says "7 sets · 3 main + 8 assisting (½)" so
  the figures add up for the reader.

## Program limit

- A free user keeps 3 programs (`freeProgramLimit`), every saved one counted:
  own, ready-made copy, saved from a workout, duplicate. At 3, creating,
  starting a ready-made program not yet copied, Duplicate and Save as program
  open the paywall.
- A user over 3 (Premium lapsed) keeps and trains them all, sees a notice and
  adds none until under 3.
- Rules cannot count, so the app checks, counting Firestore's cache.

## Compare

Against the previous measurement day is free. First stays selectable and shows
the whole comparison locked; Other date opens the paywall at once. The
measurement summary does the same.

## Plates in the workout

- For barbell, EZ and trap bar exercises a one-side bar strip sits under the
  set panel's values; it collapses to a "Plates" row. A free user sees a
  locked "Plates per side" row. While Premium is unknown neither shows.
- Bar and plates has a "Plates in the workout" switch that hides it, the free
  row too.
- A tap opens a plates sheet for that weight: below the bar it says so; when
  the plates cannot make it, the closest.

## Calculators

One page gate over the hub and every calculator; Today's row only navigates. A
free user gets the paywall over the page and goes back to Today unless they
bought or the page is no longer current.

## Warm-ups

Advanced (stored code `custom`) is Premium. A lapsed user keeps their Advanced
warm-ups in workouts and sees their sets blurred in the settings. How warm-ups
work: `spec/workout.md` › Automatic warm-up sets.

## Strength card

"Automatic" (default) picks, among exercises with an e1RM trained in the last
8 weeks, the catalogue's most popular; none in 8 weeks gives the most recently
trained. A pick (`settings.strengthCardExerciseId`) not trained in 8 weeks
shows Automatic until it is trained again. Free for everyone.

## Smart progression

Premium. `settings.progression`: Off, Suggest (default) or Auto-fill. Suggest
shows today's target, why, and a step chip, and Use fills the undone working
sets; Auto-fill fills them and the card offers Undo.

- The target comes from the exercise's last workout's working sets
  (`lib/features/workout/domain/progression.dart`):
  - every set at the top of the rep range and none at Max or Failed: one step
    up, reps back to the bottom;
  - not at the top: the same weight, one more rep on the sets below the top;
  - two workouts in a row below the range or Failed: the same; a third: 10 %
    less, rounded to the step. A run counts only at the same weight. A weight
    the step cannot lighten holds instead, so a target is never no weight at
    all;
  - timed sets add 5 s, bodyweight reps one rep; without a range last time's
    reps are the target.
- The step is the first found of: the user's pick for that exercise
  (`progressionSteps`), the smallest increase between consecutive workouts'
  best sets in their own log (on the 0.25 kg or half-pound grid), its
  `incrementKg`, its equipment's default (kg: bars, Smith and cable 2.5,
  dumbbell 2, machine 5, kettlebell 4; lb: 5, machine 10).
- Use, Not today, Undo and the free card's ✕ are kept in the local workout
  file.
- An unknown Premium status behaves as Premium.
- Free users get a "Today's target is ready" card where a target would be. Its
  ✕ hides it on every exercise for the rest of that workout; it returns in the
  next.

## Recovery map

Premium. A Today card, and Today › Recovery (`/today/recovery`) with every
muscle by state and its ready-in. `lib/features/recovery/`; the numbers are
`RecoveryRules`.

- Each working set adds fatigue 1 to each main and 0.5 to each assisting
  muscle, ×1.2 at Max or Failed and ×0.7 at Easy, fading to nothing in 72 h
  for large muscles (chest, lats, quads, hamstrings, glutes) and 48 h for the
  rest. Tired from 4, recovering from 1.
- A finished workout's sets count at its end, the workout in progress at now.
- A free user's card and page open for everyone: the models blurred behind the
  lock, with a line naming no muscle, and no list on the page. While Premium
  is unknown only the title shows.

## Timed sets

Free. Duration exercises get a stopwatch in the set panel after a 3 s lead-in,
with Pause and Stop; Stop writes the time, logs the set and starts the rest.

- Unilateral: right side, a 5 s switch, left side; the shorter one is logged.
- Stop before a second is counted logs nothing: it ends a stopwatch with no
  side measured yet, and is ignored in the switch, so a second press cannot
  throw the right side away.
- The goal signals once per side, never for a goal passed while hidden.
- It is kept in the local workout file, capped at the set's duration limit,
  and ends when its exercise is swapped or moved.
- The iOS Live Activity shows it with Pause and Stop (iOS 17+); a press
  applies at its press time even when the app handles it later. Android's
  notification shows the time without buttons.

## Exercise thumbnails

Free. `tool/thumbnails/render_thumbnails_test.dart` renders every approved
recipe on both bodies into `assets/exercise_thumbnails/`; when to run it:
`workflow/animations.md`. A row without a file shows the dumbbell square.
