# Exercise animations

Writing, checking and approving recipes: `workflow/animations.md`. The
documents' shape: `spec/data-model.md` › Content.

## Where it stands

Keep this entry current. Animations play on the exercise page for every
approved recipe, solved on the phone by `forge_motion`, and the open workout
card links to them. Approved: all 419 live exercises and their kits, on dev
and prod.

## Into Firestore

- `tool/validate_content.dart` checks recipe files against the catalogue and
  the kits: an approved recipe may use only approved kits. Geometry is checked
  by `tool/animation/validate.py`.
- `tool/import_content.dart` writes the approved recipes and kits after the
  other content, skips unchanged ones by `contentHash` and deletes the
  document of a recipe no longer approved. A removed recipe file leaves its
  document alone.
- Drafts for admins: a recipe not approved goes to `animation/draft`, and
  every kit to `animationKits/draft`. The app reads the draft pair instead
  only for a user whose ID token has the `admin` claim (`tool/set_admin.sh`),
  so admins watch drafts in the released app. Approving deletes the draft.
- An approved recipe sent back with `fix` keeps its published animation until
  the fix is approved: a flagged animation beats none.
- The app reads an animation from Firestore's cache when it holds it (a known
  absence included) and refreshes it for the next read. So an animation opened
  once plays offline, and a fixed recipe shows from the second opening.

## In the app

- The stage plays the correct form on the body of the profile's sex. Without
  an animation, while loading or on failure, it shows the still front and back
  pair.
- A mistake with a clip has a play button in Common mistakes; the stage then
  names it, with × back to the correct form. A mistake with `shown: false` has
  no play button.
- Pause and half speed are kept across clip picks and forgotten when the page
  closes; switching speed restarts the loop.
- A clip is solved when first picked, and again when the body changes.
- In the workout in progress, an exercise of an open card that has an
  animation gets a play button opening its page.
