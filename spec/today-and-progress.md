# Today and progress

What is Premium on these pages: `spec/premium-scope.md`.

## Today tab

What to do now: the workout card, a "Start empty workout" row (asks first
while a workout is in progress), the Recovery card and the calculators. This
week's strip, sets and steps belong to Progress.

- The app never calls the empty workout "free": users read that as "at no
  cost".
- The tab moves to the new day on resume. It shows no loading spinner: while a
  card does not know enough, it shows its title only.

**The workout card** shares the Programs tab's program list cubit (one
instance), so both show the same plan. It shows one of:

- The workout in progress (not an empty one) with Resume, never starting
  another. Workouts store no day name, so its program day shows only while
  that day would still give the workout its name. While it is still being
  looked for: title only, never Start.
- The active program's next day, with Start. Planned after today with none
  missed, today is a rest day: the rest-day card with "Start <day> early", or
  the done-today block if a workout was finished today.
- A missed day: Do it today, Move or Skip instead of Start, only while the
  program is open. A failed choice is reported by the prompt that made it,
  never by both tabs; a later server refusal is reported once by the shell.
- A locked premium copy's day, locked, with Start opening the paywall. While
  Premium is unknown, title only, so a missed day never shows as planned.
- No program, or a finished one: one way on, to the user's saved programs
  (none finished), else the ready-made ones.

**What is not here**: no other quick actions. Cardio is logged under Progress
→ Cardio (and from the rest-day card), past workouts on the calendar. The
calculator pages are Today routes, `/today/calculators/...`. The rest-day card
reads today's steps but only checks access, never asks the system.

## Progress tab

One card per area, each with its own cubit and failure, so one failing leaves
the others.

- Body and Strength cover the last 2 weeks (`progressCardRange`) for everyone;
  longer history is on the chart pages.
- Weekly volume: this week's sets against the active program's planned weekly
  sets, each day counted as many times as it has weekdays in the schedule;
  without a running program the count alone. It lists as many muscles as the
  Weekly volume page opens to a free user.
- Strength: which exercise it shows is `spec/premium-scope.md` › Strength
  card. The figure is "Estimated 1RM"; a change of zero reads "No change in
  …".
- Steps: no card without a health store, a link to the Steps page while not
  set up.
- **Measurement-day prompt**: under the Body card while the measurement
  reminder is on, from `measurementPromptDays` before its next date through
  that day, until a measurement day is saved in that window. Swiping hides it
  until the next date (kept on the device).

## Calendar

Progress → Calendar: the month card, then the month's list of workouts,
cardio, planned days (Start) and missed ones (Do it today).

- It follows the month's dates ±6 days live, by local start date; a range on
  one field, so no composite index. One month ahead shows planned program
  days.
- A program day done shows only as its workout; done twice on one date shows
  once, in Programs too. A next day done on its date without the program
  advancing (not loaded at finishing) counts as done, here and in Programs,
  whose missed-day prompt knows only this week's done days.
- The missed next day shows on its date as missed and again where it is
  planned now. Only the next day moves: to a day from today to its week's last
  day, and the following days follow.
- A cardio session's page finds only the 500 newest sessions.
- Unreadable programs still leave what was done shown. The calendar reports
  workout edits the server refused.

## Weekly volume

- Each completed working set counts 1 for each main muscle and 0.5 for each
  secondary one; warm-ups do not count, a drop set is one set. The same
  counting as programs (`muscleSets` in
  `lib/features/exercises/domain/muscle_volume.dart`).
- Muscles are the library's current ones, else those stored with the workout
  (retired or deleted exercises).
- Every muscle is judged against a band of 10-20 sets a week, ends included,
  whatever the user's level; every set bar uses it, the workout summary's too,
  so one workout fills little of the track.
- A workout belongs to the week of its local start date, so DST never moves
  it.
- The 12-week trend is read for everyone and shown locked to a free user. The
  Progress card reads one week, never the trend.

## Strength

- The list reads the whole `exerciseStats` collection live. It loads until
  every exercise is named or known to be gone (shown as removed, since stats
  keep no name). If that read grows too costly, the fix is a small
  last-trained index written in the same batch as the stats.
- An exercise's page shows the chart of each workout's best e1RM, its records
  and the sessions in range; an exercise that never had an e1RM shows no chart
  and every session. Records are all-time.
- A workout's best set: the highest e1RM (then heavier, then more reps) for a
  load, the least assistance (then more reps), the most reps, the longest
  time, or the heaviest timed (then longer).
- A range starts at local midnight of the same day that many months back, or
  that month's last day when shorter.
- The exercise page's Performance tab shows the same stats and links here.
- Charts are all Forge's (`Chart.line`, `Chart.bar`, `MultiSeriesChart`); no
  chart code in the app.

## Cardio

- The list follows the 500 newest sessions plus the last 366 days' workouts in
  Apple Health or Health Connect (`forge_health`): read on opening and resume,
  never stored, strength work left out.
- Those need the workouts permission (Android: READ_EXERCISE, READ_DISTANCE,
  READ_TOTAL_CALORIES_BURNED, READ_HEART_RATE); without it none are read. The
  Steps page's Allow access asks steps, then workouts.
- They show on Cardio, the Calendar and Progress's Cardio and Calendar
  (week) cards, and cannot be edited or deleted here. The week card reads
  only its week. Their tag names the store on iOS; on Android the app
  that saved them when its package is known, else Health Connect.
