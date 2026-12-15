# Exercises and content

## Exercise sync

Clients read `exercises` of every status and show only `live`: a retirement or
a return to draft must reach the incremental `updatedAt` sync. A cache whose
document count differs from the server's `count()` is rebuilt with a full
fetch.

## Content ownership

Firestore is the source of truth once seeded; `content/*.json` is the seed and
the bulk-edit path. The admin panel edits Firestore directly and leaves
`contentHash` alone, so the import skips documents edited there, and fails on
them, unless run with `--force`.

## Exercise coverage

`tool/coverage_report.dart` reports the live library's breakdown, gaps and
text defects. It exits non-zero only when the files do not validate. Kept on
purpose, do not "fix":

- the weekly-set warnings of the arm focus, glute focus, calisthenics and
  kettlebell programs, and Bodyweight Progressions' side delts and biceps:
  their summaries say so;
- hammer curls' main muscles are biceps and forearm (brachioradialis is under
  forearm);
- pike and handstand presses list mid delt as secondary, like every overhead
  press.

## Body models

Our own Dart renderer. `body_male.glb` and `body_female.glb` share mesh names:
36 parts named by muscle code, `<code>_left` and `<code>_right`, the single
`abdominal`, and the body `none`. Source drawings:
`design/body_models/{male,female}/{front,right,back,left}.png`.

## Equipment profiles

One list (`EquipmentProfile` in `vocabulary.dart`) serves onboarding's quick
picks and the catalogue's `equipmentProfile`. Profiles only store equipment
codes, so changing what a pick holds never touches stored data. Bodyweight is
always available and never stored.

## Custom exercises

Ordinary exercises wherever the catalogue is listed, marked "Custom".

- The id starts with `custom_`, which tells the kind; catalogue ids start with
  `ex_`.
- They have no level, pattern or family, so level and pattern filters never
  match them, and they have no alternatives or variations and are no one's.
- They sort first, by name, in popularity order. A name may repeat a catalogue
  name. No equipment means unspecified: doable with any.
- Deleting one removes it from the favourites in the same write. Programs show
  it as unavailable, like a retired exercise; workouts keep their copy.
- The limit of 500 is checked by the app on create, counting Firestore's
  cache.

## Exercise list

The Exercises tab opens on the interactive model under a search box. The box
is an entry, not a field: it pushes the one list page (`/exercises/list`,
declared before `:id`) above the model, so back returns to the model as it
was.

- Search, filters and sort are app-wide while the app runs; a user change
  resets them.
- A muscle tapped on the model opens `/exercises/list?muscle=<code>` and
  belongs to that visit, held only by the location: arriving makes it the only
  muscle filter and clears the search; leaving, or a link to another muscle,
  removes it again unless the user changed the muscle filter meanwhile. So the
  box always opens without a muscle chosen on the model.
- While that muscle is the only one filtered, the list switches between
  exercises it is a main muscle of and those that also work it. One muscle
  picked by hand in the filter sheet is a plain filtered list.
- Every exercise list is this one widget. The picker (programs, generator,
  workout, workout history) uses it with its own state.
- The picker route (`…/pick`) takes `max`, `multiple` and `form` (`add`,
  `swap`, `replace`). Add opens from the root navigator over the tab bar; Swap
  and Replace at the sibling `…/swap` inside their tab. Each place sets its
  list's maximum: 40 a workout, 20 a program day. Creating a custom exercise
  from it opens the form above (`…/pick/new?name=`); the picker then waits at
  most 5 s for the catalogue to hold the new one.

## Exercise detail

- The menu's actions are the same wherever the page opens. Anything an
  exercise lacks is left out; a custom one has no tabs and no animation.
- A same-family alternative is listed once, as a variation. A row opens that
  exercise in the same tab.
- Catalogue exercises have no user note.
