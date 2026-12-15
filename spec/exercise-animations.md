# Exercise animations


- **Where it stands** (keep this entry current): built end to end;
  animations play in exercise detail and on the open workout card for
  every approved recipe, solved on the phone by `forge_motion`. Approved:
  all 419 live exercises and their kits, on dev and prod.
- **Writing recipes**: tools, format rules, batch order and steps, and the
  checks before approval are in `workflow/animations.md`.
- **In Firestore**: `tool/validate_content.dart` checks recipe files
  against catalogue and kits (only approved kits in an approved recipe);
  geometry stays with `tool/animation/validate.py`. `tool/import_content.dart` writes
  `animationKits/main` and each approved recipe's
  `exercises/{id}/animation/main` after the other content, skips unchanged
  ones by `contentHash`, and deletes the document of a recipe no longer
  approved (a removed recipe file leaves its document alone).
  - Drafts for admins: a non-approved recipe is written to
    `exercises/{id}/animation/draft` and every kit, drafts included, to
    `animationKits/draft`. The app reads the draft pair instead only for a
    user whose ID token has the `admin` claim (`tool/set_admin.sh`), so
    admins watch drafts in the released app; approving deletes the draft.
    An approved recipe sent back with `fix` keeps its published animation
    until the fix is approved (a flagged animation beats none for
    everyone else).
  - The app reads animation and kits from Firestore's cache when it holds
    them (a known absence included) and refreshes from the server for the
    next read; otherwise from the server. So an animation opened once plays
    offline, and a fixed recipe shows from the second opening. No
    animation document means none; missing kits or non-JSON-object text is
    a failure.
- **In the app**: with an animation the exercise page's stage plays it,
  Movement / Muscles on the stage; with none, while loading or on failure
  it shows the still front/back pair; a custom exercise keeps its short
  page. Under the animation or still pair on both tabs the legend names
  main and secondary muscles by colour, also under the error while the
  model has failed (its message says the muscles are listed below). The stage plays correct form; a mistake with a clip plays from
  its play button in Common mistakes (How to do it), the stage's foot then
  naming it with × back to correct form; tapping that play button again
  does the same. A mistake with `shown: false` has no play button. The
  body is the profile's sex; a clip is solved when first picked and again
  when the body changes. The view turns and zooms and has pause and half
  speed: both kept across clip picks, forgotten when the page closes;
  switching speed restarts the loop. In the workout in progress only, each
  exercise of an open card that has an animation gets a play button
  opening its page.
