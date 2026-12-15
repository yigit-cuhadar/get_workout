# Vocabulary

Stored as string codes. The lists are the enums of
`lib/features/exercises/domain/vocabulary.dart` (exercise fields) and
`functions/src/generator/vocabulary.ts` (generator's: goal, generatorTier,
sensitiveArea, focusArea, equipmentStyle, slotRole). What the lists do not
say:

- **muscle**: 18 codes, equal to the body model's groups. Muscles the model
  lacks go to the nearest group (rhomboids → `trap`, serratus → `pec`, neck
  → `trap`, tibialis → `calf`, rotator cuff → `rear_delt`, brachioradialis
  → `forearm`). Hip flexors have no group; a hip flexor stretch is filed
  under `quads` (rectus femoris). The custom-exercise and user-library
  readers skip unknown codes, so a newer version's documents load without
  them; the catalogue's reader does not — an exercise carrying a code this
  build has never heard of is dropped from the library whole (search,
  filters and the model lose it; programs and history fall back to their
  stored name). So a new code is published only once the release carrying
  it is live and `min_version_ios`/`min_version_android` are raised.
- **equipment**: `box` is any plyo box, step or raised surface;
  `back_extension_bench` covers back extension and GHD benches.
  `bodyweight` means no equipment, so it is only ever listed alone.
- **laterality**: a `unilateral` set is logged once and means "per side".
- **position**: `supported` is on the arms (dips, L-sit, ring support),
  `inverted` is head down (handstands).
- **generatorTier**: how good an exercise is for a generated program, among
  exercises of its own equipment: `staple`, `standard`, `fallback` (only
  when nothing better fits), `never`.
