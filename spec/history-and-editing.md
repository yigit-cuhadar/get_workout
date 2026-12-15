# History and editing

## History

The calendar's list (`spec/today-and-progress.md` › Calendar) holds the
month's finished workouts, read with the month, no paging.

- The workout page names exercises from the catalogue, else by the stored name
  (retired or deleted); a missing program shows as deleted. It shows the
  active copy's run week (`ProgramSchedule.runWeek`, none before the run
  started), and a record tag only on a set holding a record the exercise still
  keeps.

## Editing workouts

- Edit, delete and add-past each store the workout in one batch and never
  change `activeProgram`. Moving a program workout's start only moves the day
  shown as done.
- Edits keep ticked sets only. A future start or end, or a duration over 24 h,
  is refused.
- The batch carries the rebuilt stats of every touched exercise, before and
  after, only when the server returned all their workouts within 2 s after
  pending writes; never from the cache, which may lack workouts. Every touched
  exercise then joins the stale-stats list and is rebuilt from the server, as
  after finishing. An exercise with over 500 workouts keeps its stats on both
  paths, so they may stay stale after an edit.

## Past workout

- The calendar's + asks the date (up to today), start time, duration and, with
  an active program, a program day whose exercises fill the page. The workout
  stores no program.
- There is no name field: it is named after its program day, else "Workout".
- Saving with unticked sets asks first and leaves them out.

## Editing a workout that changes elsewhere

The edit page follows the stored workout. Changed elsewhere: saving is blocked
until a reload, which drops the edits, or a discard. Deleted elsewhere: only
discard. A save never re-creates a deleted workout.

## Unconfirmed workouts

- A workout with an unconfirmed change (`hasPendingWrites`) can be viewed but
  not edited or deleted; its page says it waits to sync.
- Deleting a confirmed workout also removes it from the device's
  awaiting-confirmation list, so an in-flight confirmation never brings it
  back.
- Confirmation uses the batch's own answer: acknowledged drops the workout
  from the device even if it was deleted elsewhere since; refused brings it
  back as the workout in progress. Only for a save from before an app restart,
  whose answer is lost, does absence on the server count as refused.
- A refused edit or delete is undone by Firestore with its stats (one batch)
  and reported on the calendar.
