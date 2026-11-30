# Exercise animations

How an exercise animation recipe is written, checked and released. Where
the work stands, and how recipes reach Firestore and the app, are in
`SPEC.md` › Feature notes › Exercise animations.

- **Tools** (`tool/animation/`; prerequisites in `SPEC.md` › Operations; each
  script's header says what it does, `recipe.py`'s is the recipe and kit
  format reference): `preview.sh <exercise id> [keys|loop|hands]
  [male|female]` renders correct form and every mistake into
  `build/animation/`; `validate.py` checks recipes on both bodies;
  `batch.py` prints counts by status, kits and the next batch; `page.py`
  builds a batch's review page (after a fix, re-render the loops and look
  at a frame of the page's own copy before publishing); `export.py` writes
  the skinned bodies and `.rig.json` files into `assets/models`.
- **A recipe**: correct form and the exercise's mistakes, each a set of
  timed key poses; the gear; a status. A mistake is the correct form with
  the few values that go wrong changed, the catalogue `mistakes` line it
  shows, and the body region to ring. A mistake no pose can show
  (breathing, tempo, load) gets no animation and the recipe says so; a
  drop ending in a visible bounce is shown. A pose gives pelvis, spine
  angles, where each hand grips and foot stands, where elbows and knees
  point; the solver does the rest. Muscles come from the catalogue's
  `mainMuscles`/`secondaryMuscles`, never the recipe.
- **Between keys**: motion rests only at the first and last key, at a hold
  (same pose twice in a row) and where it turns back (same pose before and
  after a key); it passes through other keys at speed, so a mid pose
  shapes the path without a stop. A hand moving between two keys keeps
  the arm's stretch (a straight arm swings straight, not along the chord);
  a hand that stays is left where the pose puts it. `pose.py` and
  `forge_motion` do the same.
- **Feet**: a foot takes a `roll` (sole turning inward) besides toe-out
  and toes-down. A standing foot does not slide but may pivot between
  keys, and stands elsewhere after a key that lifts it (a step): between a
  standing and a lifted key it travels as a lifted foot from where its
  ankle was. So a body can step, walk, jump and switch sides in one loop.
- **Gear**: a piece of equipment is a kit in
  `content/animations/_kits.json`, built from boxes, cylinders and balls
  that stand still, follow both hands, one hand or one foot, or stretch
  between two points (a cable); each kit has its own status (`draft`,
  `approved`); all use four tones (`gear`, `steel`, `pad`, `plate`). A
  recipe only names kits, places them and sets the few values a kit offers
  (a plate's size); the validator refuses anything else. A new or changed
  kit is rendered and checked on its own before use; a change re-renders
  every exercise using it. Every exercise stands on a light floor disc
  with the body's soft shadow, in preview and app.
- **Format additions** (`forge_motion` follows; fixtures in
  `tool/animation/fixtures/`, rendered by `preview.sh` from their path):
  - a gear point may sit on any bone (`{"bone", "at"}`), or turn about a
    line between two points by degrees (`{"turn", "about", "by"}`: a
    kettlebell flipping onto the forearm, a jump rope's arc);
  - a pose may set kit values (`values`), blending key to key; a kit may
    `cycle` a value, so a loop ends a whole turn on;
  - a mistake may bring its own `gear`; a mover may measure `from` a named
    pose;
  - a recipe with `travel` moves over the floor: feet are given on the
    floor, which slides back under the body at even speed, with
    `floor_mark` lines (|travel| / n apart, n = nearest whole number to
    |travel| / 0.5 m, cut to the disc) moving with it; disc, shadow and
    fixed gear points stay with the body. Travel is at least 0.25 m a loop;
  - a hand's `thumb` is [roll, swing, open?]: `open` (default 0) turns the
    thumb away from the palm about the axis across it, to oppose the
    fingers across a ~3.5 cm plate (curl 20, thumb [0, 30, 90]);
  - a gear point may be aimed (`{"aim": [from, to, up], "at"}`): `at` in a
    frame at `from` whose z points to `to` and x toward `up`, so a ring
    lies along its strap whatever the hand does.
- **Status** (in the recipe file): `draft`, `review` (rendered, waiting
  for its check), `approved`, `fix` with the owner's `note`. A mistake
  carries its own status. Only `approved` recipes are imported. The count
  in `SPEC.md`'s Where it stands is the only state kept.
- **Order** (popular first): whole families, the family whose most
  popular exercise still lacks an approved recipe first, then
  `familyRank`; equipment group is only printed. A batch is about 15
  exercises with their mistakes (fewer, bigger reviews), never splits a
  family, and is shared by three writers, each with whole families and
  their kits.
- **A batch, step by step** (nothing waits for the owner):
  (1) list the batch (`batch.py`), build any missing kit; (2) write the
  recipes, one family per Implementer so no two touch a file, rendering
  key poses and correcting until `validate.py` and the checks below pass;
  (3) each writer checks its own sheets against the checks and the
  exercise's `setup`, `execution`, `mistakes` and `cues` (no Reviewer:
  only code features get one); fixes go back through 2; (4) statuses become `approved`, the count in `SPEC.md` is updated,
  the PR opens with auto-merge, and once merged the batch is imported to
  dev and prod (standing exception to asking before prod); (5) the owner
  is told what shipped, a line per exercise on what to look at. A mistake
  the owner reports later sets that recipe to `fix` with the note for the
  next batch. A batch needing a solver, body file or app change not yet in
  a released build is held from prod until that build is out, and the
  owner is told.
- **Checks before an exercise is approved**: a standing pose has locked
  knees (leg stretch ≥ 0.995); a grip matches how the bar is really held,
  looked at in the `hands` close-ups of both bodies, not only solved (bar
  through the closed fist at the finger base, fingers wrapped, thumb
  closed with them, wrist straight or stacked over the forearm); no limb
  past its reach (preview prints each limb's stretch; above 0.99 means the
  target was not reached); standing feet flat and not sliding; hands stay
  on the bar or handle all loop; the bar or handle follows the path the
  exercise's text describes; gear does not pass through body or floor;
  start and end pose match so the loop does not jump; lowering slower than
  lifting; nothing contradicts the exercise's `mistakes`.
  **From the owner's review** (every recipe passes these too): no hand,
  forearm or elbow goes into thigh, knee, hip, belly or chest (sit-up top,
  Russian twist, deep squat hold, sumo squat, kettlebell deadlift); a bar
  or dumbbell goes round the body between keys, by a mid key, never
  through it (hip thrust, snatch, sumo deadlift, cleans); an elbow angle
  the movement keeps is the same at every key, i.e. the same arm stretch
  in the preview (raises, flies, shrugs, straight-arm pulls, swings), and
  arms hanging with a weight are straight at every key, deadlift top
  included; no ankle, foot, knee, thigh, shoulder or forearm turns where
  no joint turns: a direction flipping between keys spins the limb, and a
  foot in the air points as a relaxed foot, the same at every key unless
  the movement turns it; on a bench hips and the whole back lie on the
  pad, centred, never on its edge or corner; a bar resting on back or
  shoulders touches them; nothing hangs in the air that would fall (a
  renegade row always has one hand down); nothing is faster than a person
  does it; a mid pose shapes the path and a hold is the same pose twice,
  with about the same speed either side of a mid key; a movement that
  reads wrong as a whole is rebuilt from the exercise's `setup` and
  `execution`. A session checks these on rendered key poses from two
  angles, and with a script sampling every clip frame by frame where it
  has one; it says which recipes it only checked by numbers. Accepted: one
  pose cannot seat both bodies, so a back sinks 1-3 cm into a pad on the
  male body where it just touches on the female; a band crossing the body
  where a real band rubs may press in by up to its own radius.
- **Hands**: the grip point (`GRIP` in `pose.py`) sits where two finger
  joints curled 75 degrees each close round a 28 mm bar; the thumb turns
  about its base by 1.2× the curl, or as the hand's `thumb` [roll, swing]
  says: roll about the fingers' direction toward the palm, swing about the
  palm's normal toward the little finger; a pinch on a plate's rim is
  `curl` ~10, `thumb` ~[100, 30]. A bar grip uses `curl` 75. A hand
  holding the bar elsewhere says so with `hold` ([along the fingers, into
  the palm]): the front squat's rack rests the bar on the fingers (`hold`
  [0.10, 0.028], `curl` 30). The same numbers live in `forge_motion`; the
  two change together. An EZ bar does not turn with the hands, so its
  bends lie across the palm only at the bottom.
- **What the body models taught**: at rest palms face forward, not the
  thighs; arms are short for the height, so a deadlift starts with a
  near-horizontal back; the female hand ends higher than the male, so
  landmarks are measured, not assumed. The viewer sorts whole triangles by
  depth: gear is cut into cells of at most 9 cm and must not overlap the
  body. The rig and export tools accept an already skinned body file.
