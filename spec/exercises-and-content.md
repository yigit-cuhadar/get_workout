# Exercises and content


- **Exercise sync**: clients read `exercises` of every status (so
  retirement or return to draft reaches the incremental `updatedAt` sync)
  and filter to `live` on device. A cache whose document count differs from
  the server's `count()` is rebuilt with a full fetch.
- **Content ownership**: Firestore is the source of truth once seeded;
  `content/*.json` is the seed and bulk-edit path. The admin panel edits
  Firestore directly and leaves `contentHash` alone, so the import skips
  (and fails on) documents edited there unless `--force`.
- **Exercise coverage** (`tool/coverage_report.dart`): reports the live
  library's breakdown, gaps and text defects; exits non-zero only when the
  files do not validate. Generator rules are checked by
  `generatorRulesCheck`. Seed: 422 exercises, 419 live. Kept on purpose:
  weekly-set warnings of the arm focus, glute focus, calisthenics and
  kettlebell programs and Bodyweight Progressions' side delts and biceps
  (focus or equipment-limited programs whose summary says so); hammer
  curls' main muscles are biceps and forearm (brachioradialis is under
  forearm); pike and handstand presses list mid delt as secondary like
  every overhead press.
- **3D model**: our own Dart renderer. `body_male.glb` and
  `body_female.glb` share mesh names (36 parts, see Body model files); the
  app loads the user's sex. The exercise page shows front and back side by
  side, worked muscles coloured, fixed so the page scrolls over them; the
  Exercises tab's model stays interactive.
- **Equipment profiles**: one list (`EquipmentProfile` in
  `vocabulary.dart`) serves onboarding's quick picks and the catalogue's
  `equipmentProfile`. Bodyweight is always available and never stored.
  Profiles store only equipment codes, so changing a pick's equipment
  never touches stored data.
- **Custom exercises**: ordinary exercises wherever the catalogue is
  listed, marked "Custom". Ids are `custom_` + a Firestore auto id (never
  collide with `ex_...`; the id tells the kind). No level, pattern or
  family: level and pattern filters never match them; no alternatives or
  variations, and are no one's. They sort first, by name, in popularity
  order. A name may repeat a catalogue name. Empty equipment means
  unspecified, doable with any; bodyweight with other equipment is refused
  on Save. Deleting one removes it from favourites in the same write;
  programs show it as unavailable like a retired exercise, workouts keep
  their copy. Added to a program it rests 90 s by default. The 500 limit is
  checked by the app on create, counting Firestore's cache; rules cannot
  count.
- **Exercise list**: the Exercises tab opens on the interactive model
  under a search box. The box is an entry, not a field: it pushes the one
  list page (`/exercises/list`, declared before `:id`) above the model, so
  back returns to the model as it was. The page holds search, filters,
  sort, count, favourites and + for a custom exercise. From the box the
  search starts empty and takes focus once the route transition completes.
  A muscle on the model opens `/exercises/list?muscle=<code>` without the
  keyboard; one gesture opens one page (a muscle opens nothing while a
  page covers the model).
  - State: search, filters and sort are app-wide while the app runs (a
    user change resets them). A model-chosen muscle belongs to that visit,
    held only by the location: arriving makes it the only muscle filter and
    clears the search (other filters and sort stay); leaving (back,
    re-selecting Exercises, a `go` elsewhere) or a link to another muscle
    removes it again, unless the user already removed or changed the muscle
    filter. So the box always opens without a model-chosen muscle.
  - While the page's muscle is the only muscle filtered, the list switches
    between exercises it is a main muscle of and those that also work it,
    each with its count, search/filters/sort applying inside. Removing it
    or adding another muscle gives the plain list; one muscle picked by
    hand in the filter sheet is a plain filtered list.
  - Every exercise list is this one widget; the picker (programs,
    generator, workout, workout history) uses it with its own state and no
    sections. The picker route (`…/pick`) takes `max`, `multiple` and
    `form` (`add`, `swap`, `replace`); Add opens from the root navigator
    over the tab bar, Swap and Replace at sibling `…/swap` inside their
    tab; each place sets its list's max (40 a workout, 20 a program day).
    Creating a custom exercise from the picker opens the form above it
    (`…/pick/new?name=`); the picker chooses the new exercise once the
    catalogue holds it (5 s at most).
- **Exercise detail**: the ⋯ menu offers "Add to workout" (the workout in
  progress, else asks to start one), "Add to program", favourite and, for
  a custom exercise, Edit and Delete, the same wherever the page opens.
  Anything an exercise lacks is left out (a custom one shows model, tag,
  logging type, equipment and Note only). Similar exercises lists
  variations and alternatives; a same-family alternative is listed once,
  as a variation; a row opens that exercise in the same tab. Catalogue
  exercises have no user note: `users/{uid}.exerciseNotes` is no longer
  read or written and stays in old documents. Records and progress are on
  the strength page, opened from Progress.
- **Body model files**: the 36 parts of both `.glb` files are named by
  muscle code: `<code>_left`/`<code>_right`, the single `abdominal`, and
  the body `none`. Source 4-view drawings:
  `design/body_models/{male,female}/{front,right,back,left}.png`.
