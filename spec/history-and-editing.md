# History and editing


- **History**: the calendar's list (see Calendar) holds the month's
  finished workouts, read with the month (no paging); rows have no records
  mark. The workout page (look in the studio) names exercises from the
  catalogue (custom included), else by the stored name (retired/deleted);
  a missing program shows as deleted. It shows the active copy's run week
  (`ProgramSchedule.runWeek`, none before the run started), efforts on the
  chosen scale, and a record tag only on a set holding a record the
  exercise still keeps (`GetHeldRecords`: one stats read per exercise).
- **Editing workouts**: edit, delete and add-past each store the workout in
  one batch, never changing `activeProgram`; a past workout has no program
  (a program day only fills its exercises); the edit page also deletes
  (closing with the workout's page); moving a program workout's start only
  moves the day shown as done. Edits keep ticked sets only and pass
  `isStorable`; the use case also refuses a future start/end and a
  duration over 24 h. The batch carries the stats of every touched
  exercise, before and after, rebuilt with `rebuildStats`, only when the
  server returned all their workouts within 2 s after pending writes;
  never from the cache (may lack workouts). Every touched exercise then
  joins the stale-stats list and is rebuilt from the server, as after
  finishing. Over 500 workouts an exercise keeps its stats on both paths,
  so they may stay stale after an edit.
- **Past workout**: the calendar's + asks date (up to today), start time,
  duration and, with an active program, a program day whose exercises fill
  the page. No name field: named after its program day, else "Workout".
  Saving with unticked sets asks first and leaves them out.
- **Editing a workout that changes elsewhere**: the edit page follows the
  stored workout. Changed elsewhere → save blocked until reload (dropping
  edits) or discard; deleted elsewhere → only discard. A save replaces the
  latest version, never re-creates a deleted one.
- **Unconfirmed workouts**: a workout with an unconfirmed change
  (`hasPendingWrites`) can be viewed but not edited or deleted; its page
  says it waits to sync. Deleting a confirmed workout also removes it from
  the device's awaiting-confirmation list, so an in-flight confirmation
  never brings it back. Confirmation uses the batch's own answer:
  acknowledged → dropped from the device even if deleted elsewhere since;
  refused → back as the workout in progress. Only for a save from before
  an app restart (answer lost) does absence on the server count as
  refused. A refused edit or delete is undone by Firestore with its stats
  (one batch) and reported on the calendar.
