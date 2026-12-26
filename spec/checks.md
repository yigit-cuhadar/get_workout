# Checks left

What no one has seen work yet, by where it can be checked. Delete a line once
it passes; a failure becomes an item under `SPEC.md` › Open.

## The workout page as rows, on the simulator and the emulator

Against the last section of `design/canvas/workout-rows.html`. The software
keyboard on, a program day with warm-ups, exercises done before and one never
done.

**A set, start to finish**
- The check on the open row logs its faded values; the row under it opens and
  the rest bar comes up. A quick double tap logs one set.
- A tap on a weight opens the number pad with the step bar over it and the row
  in view above both. − and + change the box, "Reps ›" and "‹ kg" move the
  typing without the pad closing, Log logs and closes it.
- A tap on a value of a closed row opens that row and the pad in one go.
- The decimal key of the region's pad types a decimal.
- A done row: "Not done" unticks it and keeps its values, its rest ends. A
  value corrected with Done returns to the set to do while the rest runs on;
  the box emptied and left shows the old value and the set stays done.
- The check of the first-time exercise without a weight: the message, the red
  box and the pad open in it.
- The options from the number, on an open, a closed and a done row: plates,
  effort (done), kind, note, remove. The note field stays above the keyboard;
  closing the sheet does not bring the number pad back.
- After an exercise's last set, logged by its check or over the keyboard, its
  card closes at the top with the effort question and the next opens under it;
  the answer moves nothing.
- The last set of an exercise far from the next one to do: its card stays in
  view with the question. An answer, or a tap on the bar, goes to the open row.
- A scroll away from the open row stays when the rest bar goes. Minimize and
  reopen: the same card and set are open and in view, not the same scroll
  position.
- Holding an exercise's header reorders the cards, the open one included.

**Other sets**
- A superset with warm-ups: the order A1, A2, round by round, the filled
  letter, the rest only after a round, "Next: round 2", both effort questions
  at the end.
- A drop set: a drop added, typed, stepped and removed; one check logs all.
- A timed set: Start, the row and the bar count together, Pause, Resume, Stop;
  Stop on a weighted timed set without a weight opens the pad in the weight.

**With the rest of the app**
- The lock screen's −15 s, +15 s and Skip during a rest move the rest bar and
  the step bar's time.
- A workout begun in the version before, some sets done and a rest running,
  goes on after the update at the same set.
- A finished workout the server refused opens again: its header shows the time
  it took, and it can be corrected and finished.
- 40 exercises in a profile build: scrolling, logging and typing stay smooth.

**Languages and text size**
- Text at 1.5, 2, 2.8 and 3.12 times: last time under the values, the bars on
  two lines, the open row whole above the keyboard, a superset's warm-up row
  under its target band too; at 375 x 667 at least the box typed in.
- German: the rest bar's next exercise, the step bar and the effort chips are
  readable. Finnish: the same.
- Arabic: rows run right to left, "85 × 7" does not read "7 × 85"; Arabic
  digits typed or pasted are taken. The header of a program day started in
  English shows the day's name alone.
- VoiceOver on a row: which set, done or not, "suggested" for a faded value,
  which drop; Log and the boxes work.

## Account deletion and the hard paywall, before the next version

With the forge release that has MobileAppForge #268 pinned (`SPEC.md` › Open).

- iOS: a member with many workouts deletes the account and goes on as a guest
  without a restart, five times, no "The client has already been terminated"
  in the native log; once with an Apple-linked account and the app open for
  more than 5 minutes; once with a workout and its Live Activity running.
- After each no `clear_offline_copy` file is left and the log has no "left
  after deletion". With that file made by hand, the next start clears the
  offline copy, online and offline.
- Offline right after a deletion: what is entered is still there after a kill
  and an offline start.
- The hard offering open: a tap on a reminder, an announcement and the lock
  screen each waits, and opens its page once Premium is bought.
- The Android emulator: the first three again.
