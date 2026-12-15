# Today and progress


- **Today tab**: what to do now: the workout card, a "Start empty workout"
  row (every day; asks first while a workout is in progress) and the
  calculators card. Week strip, this week's sets and steps are Progress's.
  The app never calls the empty workout "free": users read that as "at no
  cost". The workout card shows:
  - A workout in progress (not empty): that workout with Resume, opening
    it like the bar, never starting another. Workouts store no day name,
    so its program day shows only while that day would still give its name
    (not renamed, moved or deleted). While still being looked for: title
    only, never Start.
  - An active program: the program (opens its page), next day, planned
    date, Start. Shares the Programs tab's program list cubit (one
    instance), so both show the same plan. A next day planned after today
    with none missed makes today a rest day: the rest-day card with
    "Start <day> early", or, if a workout was finished today, a done-today
    block over the next day's row; until today's workouts are known, title
    only.
  - A missed day shows Do it today / Move / Skip instead of Start, only
    while the program is open, as in Programs; Start returns once answered.
    A failed choice is reported by the prompt that made it (never both
    tabs); a later server refusal is reported once by the shell.
  - A locked premium copy shows its day locked, Start opening the paywall;
    its missed day stays the locked block. Premium status unknown → title
    only, as Programs waits, so a missed day never shows as planned.
  - No program, or finished: one way on, to the user's saved programs
    (none finished), else the ready-made ones.

  The Recovery card draws its pair at 86 % of the card's width, so the
  rows under it are on the first screen; locked, its one line is the lock
  overlay's, with none under the key.

  No quick actions besides the calculators card (calculator pages,
  including Plates' bar and plates page, are Today routes
  `/today/calculators/...`) and the rest-day card's suggestions: cardio is
  logged under Progress → Cardio, past workouts on the calendar. The
  rest-day walk reads today's steps against `settings.stepGoal` (again on
  goal change and resume) and only checks access, never asks the system.
  No loading spinner on this tab. The tab moves to the new day on resume.
- **Progress tab**: one card per area, opening its page from anywhere on
  the card; each has its own cubit and failure, so one failing leaves the
  others. Body: latest weight with change since the previous weigh-in,
  newest body fat, last 2 weeks' weights. Calendar: this week's strip (the
  app's only one); no month count. Weekly volume (the app's only this-week
  sets): this week's sets against the active program's planned weekly sets
  (each day counted as many times as its weekdays in the schedule), the
  three most trained muscles (as many as the Weekly volume page opens to a
  free user), then how many trained muscles are in, below
  and above the band; no running program → the count alone. Strength: the
  most recently trained exercise with an e1RM, its latest workout's best
  e1RM and the change since the first e1RM of the last 2 weeks (none with
  a single estimate). Opens the strength list. Cardio: this week's
  distance, sessions, minutes. Steps (the only steps card): today against
  the goal; a Steps page link while not set up; no card without a health
  store. Body and Strength cover `progressCardRange` (2 weeks) for
  everyone; longer history is on the chart pages.
- **Measurement-day prompt**: under Progress's Body card while the
  measurement reminder is on, from `measurementPromptDays` before its next
  date through that day, until a measurement day is saved in that window.
  Swiping hides it until the next date (kept on the device).
- **Calendar**: Progress → Calendar is one scrolling page, month card then
  the month's list (studio). Follows the month's dates ±6 days live:
  workouts and cardio by local start date, a range on one field (no
  composite index). One month ahead shows planned program days. The list
  holds workouts, cardio, planned days (Start) and missed ones (Do it
  today); a date is marked for each. Planned days follow the week plan's
  logic over any range. A program day done (active program's workout of
  that day on that local date) shows only as its workout; done twice on
  one date shows once, in Programs too. A next day done on its date
  without the program advancing (not loaded at finishing) counts as done,
  here and in Programs, whose missed-day prompt knows only this week's
  done days. The missed next day shows on its date as missed and again
  where planned now. Only the next day moves: to a day from today to its
  week's last day; following days follow. A planned day starts like any
  program day, so a locked premium copy's days open the paywall. A workout
  opens its page under the calendar, a cardio session its page (which
  finds only the 500 newest). Unreadable programs still leave what was
  done shown. The calendar reports workout edits the server refused.
- **Weekly volume**: per completed working set 1 for each main muscle, 0.5
  for each secondary; warm-ups do not count, a drop set is one set. Same
  counting as programs (`muscleSets` in
  `exercises/domain/muscle_volume.dart`). Muscles: the library's current
  ones (custom included), else those stored with the workout (retired or
  deleted). Every muscle is judged against a 10-20 sets/week band
  whatever the level: below, within (ends inclusive) or above. Progress →
  Weekly volume shows one week, current first; earlier weeks browsable,
  never later. A workout belongs to the week of its local start date, so
  DST never moves it. The model is painted on the heat scale topping at
  20; a muscle with no sets keeps the body colour. Tapping a muscle lists
  the exercises and workouts that gave it sets. The 12-week trend (the
  week shown and 11 before, total sets each) is read for everyone and
  shown locked to a free user (`spec/premium-scope.md` › Sets per
  muscle). Changing week keeps the previous on screen until
  the next arrives, so the model keeps its camera. The Progress card uses
  the same use case with one week, never the trend.
- **Strength card figure**: the Progress card names it "Estimated 1RM"
  under the exercise line, and a change of zero reads "No change in …"
  rather than "0 kg in …". The summary's "Worked today" bars use the same
  weekly 10-20 band as every other set bar, so one workout fills little of
  the track.
- **Strength**: Progress → Strength lists exercises with stats (the whole
  `exerciseStats` collection, live), most recently trained first, searched
  by catalogue name, custom included; loading until every exercise is
  named or known gone (shown as removed, since stats keep no name). If
  that read grows too costly, the fix is a small last-trained index
  written in the same batch as the stats. An exercise's page opens from
  the list only: chart of each workout's best e1RM, records (best e1RM,
  heaviest weight, most reps, best set volume, longest time) with their
  sets, and sessions in range; an exercise never with an e1RM shows no
  chart and every session. A workout's best set: highest e1RM (then
  heavier, then more reps) for a load, least assistance (then more reps),
  most reps, longest time, or heaviest timed (then longer); a record's set
  among equal values is the heavier (heaviest weight: more reps). Ranges:
  2 weeks (default), 6 months, 1 year, all (beyond 2 weeks Premium:
  `spec/premium-scope.md` › Charts); a range starts at
  local midnight of the same day that many months back, or that month's
  last day when shorter. Records are all-time.
- **Charts**: all Forge's (`Chart.line`, `Chart.bar`, `MultiSeriesChart`);
  no app chart code.
- **Cardio**: Progress → Cardio is one scrolling page (studio): this
  week's summary (distance only when a session has one), 12-week minutes
  chart, sessions per week newest first; a session opens its page with
  Edit and Delete. Weeks start on the app's first weekday everywhere. The
  list follows the 500 newest sessions, plus the last 366 days' workouts
  in Apple Health / Health Connect (`forge_health`, read on opening and
  resume, never stored; cardio kinds map to the matching type, strength
  work left out). These need the workouts permission (Android:
  READ_EXERCISE, READ_DISTANCE, READ_TOTAL_CALORIES_BURNED,
  READ_HEART_RATE); without it none are read. The Steps page's Allow
  access asks steps, then workouts. They show on Cardio, the Calendar
  (read once per user, marked and counted as cardio) and the Progress
  card, and cannot be edited or deleted here. Their tag names the store on
  iOS; on Android the saving app when its package is known (Strava, Google
  Fit, Samsung Health, Garmin Connect, Fitbit and a few more), else Health
  Connect. Pace is rounded to the nearest second.
