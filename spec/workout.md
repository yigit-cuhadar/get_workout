# Workout


- **Starting a workout**: Today starts the next program day, the calendar
  a planned day, a program's page any of its days; an empty workout only
  on Today; an exercise's page adds it to the workout in progress or,
  after asking, starts one with it. With no program day to do, Today
  points to the user's own programs (Programs tab), else the ready-made
  ones. A program day waits for custom exercises to load; exercises
  really gone are left out and the user told how many. Starting while a
  workout is in progress asks: resume or discard.
- **Finishing with sets left**: the dialog names how many are unlogged;
  with more than half of them unlogged the tap was rarely meant, so Keep
  going is the filled button and Finish anyway a text one under it
  (`confirmLeads`).
- **Workout left open** ends itself: the device keeps the last tick time
  (`LocalWorkouts.lastSetAt`, never Firestore); `workoutIdleLimit` (4 h)
  after it, or after the start with no set done, the workout is stored
  ending at that last set, or thrown away with no set done. A local
  notification saying which (id 4, `workout` channel, only where
  notifications are allowed; never asks) is scheduled for that moment and
  moved with every set; finish or discard cancels it. Ending is checked
  by a timer while running, on coming to front and on next start. The
  summary of a self-ended workout opens by itself above the open pages,
  with Edit → `/today/workouts/:id/edit`.
- **Empty workout** (`Workout.isEmpty`: no exercise; a note alone does not
  count) is open but not in progress (`ActiveWorkoutState.inProgress`): no
  shell bar, not in the local file (an old kept one is dropped on load),
  no rest, never stored; starting another replaces it. Back, minimize,
  Discard and Finish end it without asking. A free workout is in progress
  from its first exercise; a program day or exercise page start is in
  progress at once; removing the last exercise makes any workout empty.
- **Workouts on the device**: one JSON file per user
  (`workouts_<uid>.json`, app support dir, version 2): the workout in
  progress (with optional rest and pick), finished workouts not yet
  confirmed, and exercises whose stats need rebuilding. Rewritten after
  every change (latest of a burst, atomic, so in-progress → finished is
  one write), read on launch. A user never gets another's. An unreadable
  file or unknown version is renamed `.unreadable-<time>`, never
  overwritten, and the user told. The workout id is made at start, so
  storing twice stores once.
- **Logging a set**: empty fields show a suggestion, which ticking takes;
  each value from the first that has it: this workout's previous done set
  of the same type and exercise, the same working set last time, the
  program target (weight, rep range bottom, duration). A warm-up only
  follows the warm-up before it. A done set edited invalid is unticked. A
  weighted/assisted bodyweight set without weight gets none added. Effort:
  see Effort scale. Set note ≤200 chars; durations typed in seconds.
  Implausible weight: a weight more than double the reference asks first
  (log it, or fix it, leaving the set unlogged). Reference: the closest
  earlier done set in this workout of the same type and exercise with a
  weight (so a working set is never held against a warm-up), else the
  same working set last time; none or 0 → no check
  (`implausibleWeightReference`). Unticking never asks.
- **Workout screen**: shared by the workout in progress and editing a
  stored/past workout; look in the studio. One card per exercise or
  superset/circuit; only the selected set's card is open; tapping another
  opens it on its first undone set, else its last. Sets are named
  everywhere by `setLabel`/`setToDo` ("of N" counts working sets). The
  exercise page opens above the workout (`/workout/exercises/:id`;
  `/progress/calendar/exercises/:id` above the edit page), so back returns
  to the workout as it was.
  - Reordering: holding an exercise header collapses all cards to one
    line; the card (a group moves as one, never split or dropped inside
    another) follows the finger; on drop cards reopen with the same
    selection. Not while edits are refused (saving, finishing). Screen
    readers get Move up / Move down.
  - Selection: until picked, the next set to do (`nextSet`, superset-aware),
    else the first exercise; ticking moves it to the next set to do; edits
    keep it on its set or exercise (`set_selection.dart`). The pick is kept
    in the local file (dropped if it no longer points into the workout),
    so every opening of the workout page continues where the user left.
  - Sets: tap selects; long-press offers its possible types (Warm-up,
    Working, Drop set) and Remove set (also screen-reader actions), same as
    the panel's "more" sheet. Adding asks the type (drop set only for
    rep-based); a warm-up goes after existing warm-ups, others at the end.
    Retyping keeps warm-ups first (`retypedSetPosition`): a new warm-up
    moves after the others, a warm-up made working becomes the first
    working set, normal/drop stay put; selection follows, and a running
    rest forgets its set, as for any move.
  - Set panel: at the bottom, at most `SetBarLayout.maxBottomShare` of the
    page, scrolling inside. Holds the selected set's values, a drop set's
    drops, the tick and the "more" sheet (type, note, removal); shows an
    invalid tick's message. Keyboard has Next (weight, reps, then drop
    values; off on the last) and Done; tapping another value moves typing
    there keeping what was typed. A running rest shows inside (see Effort
    scale).
- **Effort scale**: optional per working set; re-picking the chosen step
  clears it. Settings: Off, By feel (default), RIR, RPE.
  `settings.effortScale` = `feel`/`rir`/`rpe` (legacy `off` reads as
  feel); Off is `settings.askEffort` false, which only stops the question
  (efforts still shown and picked in the kept scale; picking a scale turns
  it on again). All stored as RIR 0-5 (`rpe = 10 - rir`): feel Easy 4,
  Moderate 2, Hard 1, Max 0; shown as Easy from 4, Moderate 2-3, Hard 1,
  Max 0. RIR offers 5+…0; RPE offers "6 or less" (stores 4; a stored 5
  shows as it), then 7-10. Every scale ends with Failed (last rep
  attempted, not completed): `toFailure` with RIR 0, no separate switch;
  `toFailure` always shows Failed. Effort is only stored and shown, in the
  chosen scale; nothing else uses it yet, and the help says so.
  The question: right after a working set without effort is ticked in the
  workout in progress, the panel asks its effort in place of the values,
  no Skip; never for warm-ups or past-workout edits. If the tick started a
  rest, it runs as a line above (time, +15 s, Skip rest). No timeout. It
  goes when a step is picked (stored on that set), a set picked or
  exercise opened, another set ticked (its question replaces it), any set
  unticked, an edit moves sets, or the workout finishes; hidden while
  edits are refused. After it, while that rest runs and a set is left,
  the panel is the rest countdown (+15 s, Skip rest, next set); the next
  set's values return when the rest ends or at once when a set is picked
  or added. Reopening the workout page drops a question whose tick
  started no rest, and an invalid tick's message; one with a rest stays.
  A selected done working set shows its effort under its values (never an
  undone one); the panel then takes its own height instead of its max
  share, scrolling only when taller than the page.
- **Automatic warm-up sets** (Settings, `/profile/warmups`):
  - Scheme (sets in `user_settings.dart`): Off, Light, Standard (default,
    also for users who never chose), Full, or Advanced (Premium; `spec/premium-scope.md` › Warm-ups; stored as `custom`): 1-5 sets of percent (10-95) and reps (1-20),
    in entered order. A set added to Custom starts midway from the last to
    90 % (on 5 %) with half its reps. Custom first starts from the scheme
    chosen then (Standard's sets from Off) and keeps its sets while
    another scheme is chosen.
  - Which exercises: every one, or first per muscle group: an exercise gets
    warm-ups only if no earlier `weight_reps` exercise in the workout has
    the same main muscle (first of `mainMuscles`; none → its own group).
    Bodyweight/timed ones before do not count; a loaded one counts even if
    its warm-ups were deleted. Decided as the exercise enters (program day
    in day order, superset members one after another; added or swapped
    against those before); later reordering changes nothing.
  - Stored as `settings.warmups` (`scheme`, `custom` [{`percent`,
    `reps`}], `scope` `every`/`firstPerMuscle`). Legacy
    `settings.autoWarmups` is still written (false only for Off) for older
    app versions; if the two disagree an older version wrote last and wins
    (false → Off, true with Off → Standard); without `warmups`, false is
    Off, true or missing Standard. Malformed custom sets are dropped or
    clamped; Custom without sets reads as Standard.
  - When: only `weight_reps` exercises: one empty warm-up per scheme set
    before the working sets, when the exercise enters a workout in
    progress (program day started, exercise added — also to an empty
    workout or starting with one — or swapped in with no set done). A
    swapped-in exercise that may have none loses its untouched warm-ups.
    Scheme and unit are user settings: a program day waits for them (up to
    the catalogue wait); unarrived or unreadable → no warm-ups and no ramp
    suggestion. Never on a past workout, never retroactively on a setting
    change, none if the exercise already has a warm-up or the set limit
    would be passed.
  - Values: suggestions. Warm-up n follows scheme set n (past the last,
    the last; with Off, hand-added ones follow Standard): its percent of W
    for its reps, W = first working set's weight as typed, else suggested;
    rounded to the fixed 2.5 kg / 5 lb step, never below one step nor
    above W. They follow W until typed over or ticked; W unknown or 0 →
    usual warm-up rule. In progress this applies to every warm-up of a
    `weight_reps` exercise, automatic or not; past-workout edits keep the
    plain rule.
  Warm-ups never count anywhere: no stats, volume, records, "of N" or rest.
- **Progression hint**: when every working set last time reached the top
  of the program's rep range (load-for-reps exercises with a range): the
  heaviest of them one step up, step = `incrementKg` (lb rounded to 2.5,
  min 2.5), else 2.5 kg / 5 lb. A tap fills every undone working set, then
  the hint goes. A card's "last time" is the best working set: heaviest,
  then most reps.
- **1RM**: Epley; sets above 12 reps are ignored.
- **Swapping an exercise**: same logging type keeps the sets, another gets
  as many empty ones; up to eight alternatives before the whole library.
  With sets done, only undone sets move to the new exercise, placed after
  the old one, which keeps its done sets; in a group the new one takes the
  old one's place and the finished one leaves the group, just before it.
  The picker says which sets stay logged (not warm-ups). Swap leaves the
  menu once every set is done.
- **Workout limits**: name 1-100 chars, note 1000, exercise note 500, set
  note 200, 40 exercises, 30 sets each, 5 drops per set. Rules validate
  top-level fields of `workouts` and `exerciseStats` (keys, types, sizes);
  the app checks sets before storing.
- **Rest timer**: a tick starts a rest of, in order: the exercise's rest in
  this workout (exercise menu › Rest time; `WorkoutExercise.restS`, on a
  group's last exercise, only in the local file like the goal), its
  program item's `restS`, the exercise's `defaultRestS`, the user's
  default (`settings.restTimer`: `enabled` default on, `defaultS` 90 s
  within 15-600, `notify`, `alert`). 0 is none. In a group rounds count
  working sets (warm-ups belong to no round), and only the group's last
  exercise with a working set in that round starts the rest, with the
  group's last exercise's rest (as the program estimate counts); the next
  set follows the same rounds, warm-ups first. The workout's last set to
  do starts none and ends a running one (rests between exercises stay).
  Warm-ups start none and leave a running one; drop sets rest normally. A
  new tick replaces the rest; its set no longer done ends it; an edit
  moving sets keeps it running unlinked. Finish, discard and user change
  end it. Stored as an end time on the device clock in the local file, so
  it survives minimize, background and restart. An end more than 30 min
  ahead (600 s plus "+15 s" room; +15 s never passes it) is not believed:
  dropped on load, not run when the clock went back. A damaged rest is
  dropped, a bad set position forgotten; the workout is never set aside
  for it. One that ended while away ends quietly; one reaching zero in
  front is announced per `alert` and shown over for 3 s. +15 s moves the
  end; −15 s (Live Activity only) moves it earlier, ending it at ≤15 s
  left; a moved rest keeps its start so progress does not jump.
- **Rest notification**: local, id 1, on the Android channel of the chosen
  sound (`rest_chime_vibrate`, `rest_chime`, `rest_vibrate`,
  `rest_silent`; high importance). iOS: scheduled as the rest starts
  (scheduling it at hiding never fired on a phone, as iOS suspends the
  app then), hidden while in front (forge_notifications `inFront: false`),
  cancelled (also removing a delivered one) when the rest ends in front or
  changes. Android: scheduled only on hiding, cancelled on showing or rest
  end, since Android shows it over the app. A rest moved while hidden
  (Live Activity button) reschedules in place, never cancelling first, so
  a suspension cannot leave none. Android: a rest left running when the
  app is killed in front gets none. The wish is the user's
  (`settings.restTimer.notify`, written only by their answer or the
  switch); the permission is the device's, never in Firestore. On a
  device not asked yet, any workout start asks in the app first, before
  the workout opens, only while the rest timer is on; closing is Not now;
  the system is asked only after Allow. No answer yet but notifications
  already allowed → nothing asked, Start counts as Allow. Not now is
  remembered per device (marker file in app support); a device refusal
  leaves the wish, so allowing devices still notify. Allow then asks, on
  Android, for exact alarms (else it may be late).
- **Workout on the lock screen**: drawn by the system so times run without
  the app; look in the studio. Follows `ActiveWorkoutState.inProgress`:
  from the first exercise until finished/discarded or user change or
  sign-out; kept while finishing. Nothing is shown or removed until the
  workout is loaded at start; then a leftover is updated or removed. While
  `settings.restTimer` is enabled a running rest shows instead, with the
  next set, back to the workout when over, skipped or unticked. The
  workout shows the set to do now: `nextSet` after the set ticked last in
  this run (whatever became of its rest; forgotten when that set is no
  longer done); after a restart, after the kept rest's set. Silent
  whatever `notify` says: only the rest notification announces the end.
  Every return to the front shows it again, unchanged content too, so a
  swiped-away or expired Live Activity comes back. A failed show/removal
  (also iOS with Live Activities off) is logged once and the same content
  not retried until the app shows again; changed content is tried at once.
  - Android: ongoing silent notifications on channel `rest` (default
    importance, as lower may be hidden on the lock screen), one at a time:
    the workout (id 3, counting up) or the rest (id 2, counting down with a
    timeout at its end, so the system removes it even with the app
    killed). When a rest starts the workout is scheduled back for its end
    (exact if allowed, else possibly late, never a stale countdown); it has
    its own id because a notification replaced as the countdown times out
    could be removed with it. A rest cut short drops the scheduled one and
    shows the workout at once. Both ask for Live Update promotion (Android
    16, `POST_PROMOTED_NOTIFICATIONS`). A tap opens the app with payload
    `active-workout`, handled like the iOS tap. They need the notification
    permission and never ask. No foreground service (nothing must run; it
    would need a declared type and Play review), so from Android 14 the
    user can swipe them away while unlocked, until the next change. No
    buttons.
  - iOS (16.2+, nothing below): one Live Activity per workout from the
    `RestTimer` widget extension (name and bundle id historical), started
    in front through `forge_live_activity`; texts come from the app. With
    every set done but not finished it says so and points to the app;
    logging and Finish stay in the app. During a rest: −15 s, +15 s, Skip
    (iOS 17+), as `LiveActivityIntent`s in the app's process without
    opening it: the Runner moves the shown rest at once (+15 s up to 30 min
    ahead, −15 s ending it at ≤15 s left, Skip ending it) and hands the
    press to Dart, which answers only once the workout's rest and the rest
    notification are moved (≤5 s), so iOS keeps the app awake until then.
    A press before Dart listens waits in the Runner's user defaults until
    the app next listens, perhaps only when the user opens it; presses
    older than 4 h (`workoutIdleLimit`, after which a workout has ended
    itself) are dropped. A press counts at its time: Pause, Resume and Stop
    act at it however late they arrive; −15 s, +15 s and Skip only when the
    rest running at the press is the current one (not after it ended, as
    on a stale activity, nor before a rest started later in this run), and
    then on that rest as it is now. A press while stale is applied. No
    push updates (`pushType: nil`), so the app cannot change it while
    suspended: stale date = rest end, and the widget draws the rest only
    while not stale and its end is ahead. iOS does not always redraw then
    on a phone, so the rest card leads with the next set, the rest a row
    under it, and at zero already reads as that set. iOS ends an activity
    after 8 h (lock screen up to 4 h more); the next show in front (every
    return to the front) starts a new one, as after a swipe-away. A tap off the buttons opens
    `getworkout://workout` (`getworkout` scheme in `CFBundleURLTypes`); the
    Runner keeps the URL until Dart takes it, so a launching tap is not
    lost; Flutter deep linking is off (`FlutterDeepLinkingEnabled` false).
    The tap joins the notification taps' path: held until the app is past
    start and the workout loaded, then the workout page is pushed through
    the router as from the minimized bar (so the unsaved-changes guard
    sees it), unless already open or no workout in progress. No App Group
    and no `live_activities` plugin (it needs iOS 16.1 app-wide): the app
    keeps iOS 15, ActivityKit weak-linked.
  - iOS traps: content the extension cannot decode draws as an empty
    workout with no error, so a key renamed in
    `ios_workout_lock_screen.dart` must be renamed in
    `WorkoutActivityContent` too. `RestTimer` signing problems show only
    in the device log (`sudo log collect --device-udid …`); a stale
    free-team profile made iOS end each activity at once, fixed by
    deleting it and building with `xcodebuild
    -allowProvisioningUpdates`. An activity started by a build before the
    bridge moved into `forge_live_activity` is invisible to the app and
    stays until iOS ends it.
- **Finishing**: the workout, its exercises' stats and, when it did the
  active program's next day, the program advance
  (`users/{uid}.activeProgram`) are one batch (all or none; works
  offline). Advancing is decided from the programs the device knows then;
  if not loaded the program is left and the summary says so. The finished
  workout stays on the device until its batch is acknowledged (see
  Unconfirmed workouts); one refused comes back as the workout in
  progress once none is open, and the user is told, so none is lost; its
  program advance went back with the batch.
- **Workout times**: `startedAt`/`finishedAt` are device-clock, so offline
  workouts keep real times; `finishedAt` ≥ `startedAt`. A program day
  counts as done on the local date its workout started.
- **Records**: heaviest weight (every type with a weight except assisted),
  best e1RM and best set volume (`weight_reps`, `weighted_bodyweight` on
  added weight), most reps (rep types), longest duration (duration types).
  Warm-ups never count: a warm-up-only session adds no history point and
  leaves "last time" (working sets only). A drop set's volume includes its
  drops; its other records use its first part. A record must be beaten,
  not equalled; an exercise's first workout sets records but celebrates
  none (summary or page tags).
- **Workout summary**: duration, exercises, working sets, records (no kg
  volume shown; `volumeKg` still computed and kept in stats), then muscles
  worked and each exercise's done sets, a group as one block; look in the
  studio. The comparison reads the program's finished workouts by
  `programId` (no composite index), server within 2 s else cache, before
  the batch is written. A free workout offers Save as program (see
  Programs). A program day offers saving its changes to the day instead,
  only when the workout changed it: exercise added/removed/swapped, order,
  a working set count or a rest (not reps or weights), judged on the
  workout before finishing (every set) against the day's items
  (`changedProgramDay`). It asks first; then the day's next workouts use
  these exercises and sets (kept items keep targets, new ones take them
  from their sets). The offer goes once saved.
- **Stats update**: computed at finishing from the server's stats when it
  answers for all within 2 s, else the cache's (transactions do not work
  offline). Cache-based stats, and unreadable ones (left alone, not
  overwritten), are listed on the device and, once the finished workouts
  are confirmed, rebuilt from that exercise's workouts read from the
  server (`rebuildStats`, ≤500 workouts; beyond, left). This also repairs
  two devices finishing at once. History keeps the latest 1000 points,
  each with its `workoutId`. A rebuild first waits for the device's
  pending writes (offline: until online), so it never reads past an
  unseen edit. A rebuild crossed by an edit or finish of the same user
  runs again, so the last stats write always follows every change.
