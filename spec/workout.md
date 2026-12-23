# Workout

Logging a workout, from start to stored. Stored fields: `spec/data-model.md` ›
Per user. Smart progression, plates and timed sets: `spec/premium-scope.md`.

## Starting a workout

- Today starts the next program day, the calendar a planned day, a program's
  page any of its days. An empty workout starts only on Today. An exercise's
  page adds it to the workout in progress or, after asking, starts one with
  it.
- A program day waits for custom exercises to load; exercises really gone are
  left out and the user told how many.
- Starting while a workout is in progress asks: resume or discard.

## Empty workout

`Workout.isEmpty` is no exercise; a note alone does not count. It is open but
not in progress (`ActiveWorkoutState.inProgress`): no bar over the tabs, not
in the local file, no rest, never stored, and starting another replaces it.
Back, minimize, Discard and Finish end it without asking. A free workout is in
progress from its first exercise; removing the last one makes any workout
empty.

## Workouts on the device

One JSON file per user (`workouts_<uid>.json`, app support folder, version 2):
the workout in progress with its rest and pick, finished workouts not yet
confirmed, and exercises whose stats need rebuilding.

- Rewritten atomically after every change, so in progress to finished is one
  write. A user never gets another's.
- An unreadable file or unknown version is renamed `.unreadable-<time>`, never
  overwritten, and the user is told.
- The workout id is made at the start, so storing twice stores once.

## Workout left open

- The device keeps the time of the last tick (`LocalWorkouts.lastSetAt`, never
  in Firestore). `workoutIdleLimit` (4 h) after it, or after the start with no
  set done, the workout is stored ending at that last set, or thrown away with
  no set done.
- One the server refused never ends itself: only the user finishes or discards
  it. `lastSetAt` then holds the end it had, which Finish stores; a set ticked
  within 4 h of it moves it, a later one is a correction and does not. It
  neither keeps the screen on nor shows on the lock screen, and its sets
  recover from that end.
- A program day ending itself waits up to 5 s for the programs, which at a
  launch arrive after the workout, so that its program moves on.
- A local notification saying which is scheduled for that moment and moved
  with every set; finish or discard cancels it. Only where notifications are
  allowed; it never asks.
- Ending is checked by a timer while running, on coming to the front and at
  the next start. The summary of a self-ended workout opens by itself, with
  Edit.

## Logging a set

- Empty fields show a suggestion, which ticking takes. Each value comes from
  the first that has it: this workout's previous done set of the same type and
  exercise, the same working set last time, the program target. A warm-up only
  follows the warm-up before it.
- Typing never unticks a done set: an empty box, or a value it could not have
  been done with, leaves the one from before the typing, which shows again
  when the typing ends. Any other edit that leaves a done set invalid does. A weighted or
  assisted bodyweight set without a weight gets none added.
- The boxes take only what reads as a number: any of the languages' digits,
  "," or "." before the decimals, thousands apart, six digits at most. A value
  out of range is ringed when the set is logged, not while typing.
- Implausible weight: more than double the reference asks first. The reference
  is the closest earlier done set in this workout of the same type and
  exercise with a weight, so a working set is never held against a warm-up,
  else the same working set last time; none or 0 means no check
  (`implausibleWeightReference`).

## Workout screen

The workout in progress only; a stored or past one is edited in a table
(`spec/history-and-editing.md`). One card per exercise or group; only the
selected set's card is open, its sets as rows, a group's round by round after
its warm-ups. The exercise page opens above the workout, so back returns to it
as it was.

- One row is open (`ActiveWorkoutState.openSet`): the selected set, or none
  once the last set is ticked, until a done one is picked. Only its check
  logs; a tap on another row opens that one. For half a second after a set was
  logged taps do nothing (`TapPause`), so a double tap logs one set.
- A refused log opens the keyboard in the first value missing or out of range.
  "Done" over the keyboard, on a done set, goes back to the set to do it was
  picked from.
- The bottom shows one thing: the step bar while typing, else the stopwatch,
  the rest, Finish workout once every set is done, nothing.
- Each second of a rest or a stopwatch rebuilds only the bottom and the row
  being timed.
- The open row stays in view as another opens and as the keyboard or a bar
  takes room, unless the user scrolled away (`KeepInView`); every card is laid
  out, so any can be scrolled to. An exercise just finished whose effort
  question does not fit on the screen with the open row stays in view instead,
  until it is answered, another row opens or the bottom is touched.
- The set's options stay with their set when a change of kind moves it, and
  close when the set or the workout goes.

- Reordering: holding an exercise header collapses all cards; a group moves as
  one and is never split or dropped inside another. Not while edits are
  refused (saving, finishing). Screen readers get Move up and Move down.
- Selection: until the user picks, the next set to do (`nextSet`,
  group-aware). Ticking moves it on; edits keep it on its set
  (`set_selection.dart`). The pick is kept in the local file.
- Retyping keeps warm-ups first (`retypedSetPosition`): a new warm-up moves
  after the others, a warm-up made working becomes the first working set. A
  running rest forgets its set, as for any move.
- A card's "last time" is the best working set: heaviest, then most reps.
- Limits: name 1-100 characters, workout note 1,000, exercise note 500, set
  note 200, 40 exercises, 30 sets each, 5 drops a set. The rules validate only
  top-level fields; the app checks sets before storing.
- 1RM is Epley; sets above 12 reps are ignored.

## Effort scale

Optional per working set. By feel (default), RIR or RPE; picking the chosen
step again clears it.

- "Off" is `settings.askEffort` false: it only stops the question. Efforts are
  still shown and picked in the kept scale, and picking a scale turns the
  question on again.
- Every scale stores reps in reserve 0-5 (`rpe = 10 - rir`), and Failed (last
  rep attempted, not completed) as `toFailure` with RIR 0; the mapping is in
  `effort.dart`. Smart progression and the recovery map read it.
- Asked once per exercise of the workout in progress, when none of its
  working sets is left to do: by a tick, or once the undone ones are removed
  or swapped to another exercise. A superset or circuit asks for all its
  exercises after its last round. An exercise left with an undone set,
  warm-ups and past-workout edits are never asked.
- The answer goes to the exercise's last working set only. The other sets have
  no effort unless rated one by one; progression and recovery take an unrated
  set as neither easy nor hard.
- What is asked (`asking`) lasts until the next exercise is finished, answered
  or not, and is not kept on the device. A working set to do again in it (one
  added or unticked) hides it until that is done; finishing a rated exercise
  again leaves an unanswered one open.
- It stands on the finished exercise's card, closed or open, and stays after
  the answer. It has no Skip and no timeout. Any other done working set is
  rated in its options.

## Automatic warm-up sets

Setting `settings.warmups`, page `/profile/warmups`: Off, Light, Standard
(default), Full or Advanced (`custom`, Premium). The sets of each are in
`user_settings.dart`. Warm-ups count nowhere: no stats, volume, records, "of
N" or rest.

- Which exercises: every one, or the first per muscle group: none if an
  earlier `weight_reps` exercise in the workout has the same first main
  muscle. Bodyweight and timed ones do not count; a loaded one counts even if
  its warm-ups were deleted. Decided as the exercise enters; later reordering
  changes nothing.
- When: only `weight_reps` exercises, as they enter a workout in progress
  (program day started, exercise added, or swapped in with no set done). Never
  on a past workout, never retroactively, none if the exercise has a warm-up
  already or would pass the set limit. A swapped-in exercise that may have
  none loses its untouched warm-ups.
- A program day waits for the settings, up to the catalogue's wait; not
  arrived or unreadable means no warm-ups.
- Values are suggestions: warm-up n is the scheme's percent of W, the first
  working set's weight as typed, else as suggested. Rounded to 2.5 kg or 5 lb,
  never below one step nor above W. They follow W until typed over or ticked.
  W unknown or 0: the usual warm-up rule. In progress this holds for every
  warm-up of a `weight_reps` exercise, hand-added ones too (with Off they
  follow Standard); past-workout edits keep the plain rule.
- Custom sets: 1-5 of 10-95 % and 1-20 reps, in the entered order, kept while
  another scheme is chosen. Malformed ones are dropped or clamped; Custom
  without sets reads as Standard.
- The legacy `settings.autoWarmups` is still written, false only for Off, for
  old app versions. If the two disagree an older version wrote last and wins:
  false is Off, true with Off is Standard.

## Swapping an exercise

- The same logging type keeps the sets, another gets as many empty ones.
- With sets done, only the undone ones move to the new exercise, placed after
  the old one, which keeps its done sets. In a group the new one takes the old
  one's place and the finished one leaves the group, just before it.
- At 40 exercises a swap with sets done is refused as adding is: it would
  make one more.
- Swap leaves the menu once every set is done.

## Rest timer

- A tick starts a rest of the first found: the exercise's rest in this workout
  (`WorkoutExercise.restS`, only in the local file), its program item's
  `restS`, the exercise's `defaultRestS`, the user's default (90 s, 15-600). 0
  is none.
- In a group rounds count working sets, and only the group's last exercise
  with a working set in that round starts the rest, with the group's last
  exercise's rest, as the program estimate counts.
- Warm-ups start none and leave a running one; drop sets rest normally. The
  workout's last set to do starts none and ends a running one. A new tick
  replaces the rest; unticking its set ends it; an edit moving sets keeps it
  running unlinked. Finish, discard and a user change end it.
- It is stored as an end time on the device clock in the local file, so it
  survives minimize, background and restart. An end more than 30 min ahead is
  not believed (the clock went back): dropped on load, not run. "+15 s" never
  passes that. A damaged rest is dropped; the workout is never set aside for
  it.
- One that ended while away ends quietly; one reaching zero in front is
  announced per the rest sound (`spec/app-shell-settings-and-onboarding.md` ›
  Rest sound) and shown over for 3 s.

## Rest notification

Local, id 1, on the channel of the chosen sound.

- iOS: scheduled as the rest starts, because scheduling it on hiding never
  fired on a phone (iOS suspends the app first); hidden while in front
  (forge_notifications `inFront: false`), and cancelled when the rest ends in
  front or changes.
- Android: scheduled only on hiding and cancelled on showing, since Android
  shows it over the app. A rest left running when the app is killed in front
  gets none.
- A rest moved while hidden (Live Activity button) is rescheduled in place,
  never cancelled first, so a suspension cannot leave none.
- The wish is the user's (`settings.restTimer.notify`, written only by their
  answer or the switch); the permission is the device's, never in Firestore.
- On a device not asked yet, a workout start asks in the app before the
  workout opens, only while the rest timer is on; the system is asked only
  after Allow, and then, on Android, for exact alarms (else it may be late).
  Already allowed counts as Allow. Not now is remembered per device (marker
  file); a device's refusal leaves the wish, so allowing devices still notify.

## Workout on the lock screen

Drawn by the system, so times run without the app. It follows
`ActiveWorkoutState.inProgress` until finished, discarded, or a user change;
kept while finishing.

- Nothing is shown or removed until the workout is loaded at start; then a
  leftover is updated or removed.
- A running rest shows in place of the workout, with the next set, while the
  rest timer is on. The set to do is `nextSet` after the set ticked last in
  this run; after a restart, after the kept rest's set.
- Silent whatever `notify` says: only the rest notification announces the end.
- Every return to the front shows it again, so a swiped-away or expired Live
  Activity comes back. A failed show or removal is logged once and not retried
  with the same content until the app shows again.

**Android**: ongoing silent notifications on channel `rest`, one at a time:
the workout (id 3) or the rest (id 2, with a timeout at its end, so the system
removes it even with the app killed).

- Default importance: a lower one may be hidden on the lock screen.
- When a rest starts the workout is scheduled back for its end. It has its own
  id because a notification replaced as the countdown times out could be
  removed with it.
- Both ask for Live Update promotion (Android 16,
  `POST_PROMOTED_NOTIFICATIONS`). A tap opens the app with payload
  `active-workout`. They need the notification permission and never ask. No
  buttons.
- No foreground service: nothing must run, and it would need a declared type
  and Play review. So from Android 14 the user can swipe them away while
  unlocked, until the next change.

**iOS** (16.2+, nothing below): one Live Activity per workout from the
`RestTimer` widget extension (its name and bundle id are historical), started
in front through `forge_live_activity`; texts come from the app. Logging and
Finish stay in the app. The card must stay under iOS's 160 pt or it is cut at
top and bottom.

- Buttons during a rest, −15 s, +15 s and Skip (iOS 17+), are
  `LiveActivityIntent`s that run in the app's process without opening it. The
  Runner moves the shown rest at once and hands the press to Dart, which
  answers once the rest and its notification are moved (at most 5 s), so iOS
  keeps the app awake until then.
- A press before Dart listens waits in the Runner's user defaults; one older
  than 4 h (`workoutIdleLimit`) is dropped. A press counts at its time: Pause,
  Resume and Stop act at it however late they arrive; the rest buttons act
  only when the rest running at the press is still the current one.
- No push updates (`pushType: nil`), so the app cannot change it while
  suspended: the stale date is the rest's end, and the widget draws the rest
  only while not stale. iOS does not always redraw then on a phone, so the
  rest card leads with the next set and at zero already reads as that set.
- iOS ends an activity after 8 h (up to 4 h more on the lock screen); the next
  show in front starts a new one.
- A tap off the buttons opens `getworkout://workout`. The Runner keeps the URL
  until Dart takes it, so a launching tap is not lost; Flutter deep linking is
  off (`FlutterDeepLinkingEnabled` false). It waits until the app is past the
  start and the workout loaded, then pushes the workout page through the
  router, so the unsaved-changes guard sees it.
- No App Group and no `live_activities` plugin (it needs iOS 16.1 app-wide):
  the app keeps iOS 15 with ActivityKit weak-linked.

**iOS traps**

- Content the extension cannot decode draws as an empty workout with no error:
  a key renamed in `ios_workout_lock_screen.dart` must be renamed in
  `WorkoutActivityContent` too.
- `RestTimer` signing problems show only in the device log (`sudo log collect
  --device-udid …`). A stale free-team profile makes iOS end each activity at
  once: delete it and build with `xcodebuild -allowProvisioningUpdates`.

## Finishing

- With sets left the dialog names how many are unlogged. With more than half
  unlogged the tap was rarely meant, so Keep going is the filled button.
- The workout, its exercises' stats and, when it did the active program's next
  day, the program advance are one batch: all or none, offline too. Advancing
  is decided from the programs the device knows then; not loaded, the program
  is left and the summary says so.
- The finished workout stays on the device until its batch is acknowledged
  (`spec/history-and-editing.md` › Unconfirmed workouts). A refused one comes
  back as the workout in progress once none is open, and the user is told; its
  program advance went back with the batch.
- `startedAt` and `finishedAt` are device-clock, so offline workouts keep real
  times. A program day counts as done on the local date its workout started.

## Records

- Heaviest weight (every type with a weight except assisted), best e1RM and
  best set volume (`weight_reps`, and `weighted_bodyweight` on the added
  weight), most reps, longest duration.
- Warm-ups never count: a warm-up-only session adds no history point and
  leaves "last time". A drop set's volume includes its drops; its other
  records use its first part.
- A record must be beaten, not equalled. An exercise's first workout sets
  records but celebrates none.

## Workout summary

- No kg volume is shown; `volumeKg` is still computed and kept in the stats.
- The comparison reads the program's finished workouts by `programId` (no
  composite index), from the server within 2 s else the cache, before the
  batch is written.
- A free workout offers Save as program. A program day offers saving its
  changes to the day, only when the workout changed it: an exercise added,
  removed or swapped, the order, a working set count or a rest, not reps or
  weights, judged on every set before finishing (`changedProgramDay`). It asks
  first; kept items keep their targets, new ones take them from their sets.

## Stats update

- Computed at finishing from the server's stats when it answers for all within
  2 s, else the cache's: transactions do not work offline.
- Cache-based and unreadable ones (left alone, not overwritten) are listed on
  the device and, once the finished workouts are confirmed, rebuilt from that
  exercise's workouts read from the server (`rebuildStats`, at most 500
  workouts; beyond that left). This also repairs two devices finishing at
  once.
- A rebuild first waits for the device's pending writes, so it never reads
  past an unseen edit. One crossed by an edit or finish of the same user runs
  again, so the last stats write always follows every change.
- The history keeps the latest 1,000 points.
