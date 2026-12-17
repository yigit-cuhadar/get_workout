# Store screenshots

GetWorkout's store images: the eight iPhone screenshots in every app
language, the iPhone Duo set, the Play feature graphics, and the language-free
product page header, search image and promotion images. Everything here runs
from this file and the repo; `LOCAL.md` holds the app id, the simulator's UDID
and how credentials are reached.

## What the owner picked

The row Store screenshots and creative of `design/decisions.md` has the picks;
`design/canvas/store-screenshots-redesign.html` draws them (row 0 and the
picks 4C, 5C, 6B, 7B, 8B) and `design/canvas/store-creative-redesign.html`
the header and search image (H-B, S-B). The set, in order:

| # | Screen | Capture | What it shows |
|---|---|---|---|
| 1 | benchm | `exercise_bench` | Barbell Bench Press with the elbows-flared mistake ringed, the figure drawn off screen from the app's model |
| 2 | strength | `strength` | The bench press e1RM card enlarged (Premium) |
| 3 | sets | `volume` | Sets per muscle on the 3D body over Weekly volume |
| 4 | calendar | `calendar` | Progress › Calendar: the month card and this week's list enlarged, no 3D model |
| 5 | plan | `plan` | The plan's dark header enlarged |
| 6 | today | `today` | Today's Recovery card (Premium) |
| 7 | body | `progress` | The Progress tab's Body card |
| 8 | lock | `lock` | The rest timer's Live Activity on the lock screen, dark navy wallpaper |

Every store image is free of the DEBUG ribbon, and every figure outside
shot 1 shows its exercise done right, with no mistake rings
(`tool/store/figures/lineup_*.png`).

## Languages

All 33 app languages of `spec/languages.md` get their own set, ar and he
right to left. App Store locales without an app language of their own reuse
one: en-GB, en-AU, en-CA and the 11 store-only locales (bn-BD, gu-IN, kn-IN,
ml-IN, mr-IN, or-IN, pa-IN, ta-IN, te-IN, ur-PK, sl-SI: store text only) the
English set, es-MX the Spanish, fr-CA the French, pt-PT the Portuguese.
`tool/store/upload.sh` holds that mapping.

## Files

| Path | Holds |
|---|---|
| `store/screenshots/captures/<lang>/` | Simulator captures, 1206x2622 (iPhone 17), named by the capture column above |
| `store/screenshots/<lang>/` | The finished screenshots `NN_<screen>.png`, and `feature_graphic.png` for Play |
| `lib/app/store_capture/` | The app's capture mode, debug builds only, started by the `run` file `capture.sh` leaves in the app's Documents |
| `tool/store/capture.sh` | The unattended captures: language, launch in capture mode, seed, every shot |
| `tool/store/prep_user.sh`, `tool/seed_demo.dart` | The demo account on getworkout-dev, seeded when the app asks |
| `tool/store/compose.py` | Captures + captions → finished screenshots (headless Chrome); `--ribbon` checks captures |
| `tool/store/captions.json` | Caption, subline and pill per app language and screen |
| `tool/store/check_captions.py` | Fails when a caption is missing or takes three lines |
| `tool/store/crops.json` | Per-language card boxes that override the ones `compose.py` finds |
| `tool/store/upload.sh` | The eight to every App Store locale with the forge's `tools/asc_screenshots.py` |
| `tool/store/feature.py` | The 1024x500 Play feature graphic of a language |
| `tool/store/creative.py` | `store/creative/`: header, search image and promotion images, one set for all languages |
| `tool/store/figures/` | Figures drawn off screen from the app's model: `render_mistake_test.dart` (shot 1), `render_volume_test.dart` (shot 3), `render_figures_test.dart` (the lineup) |

## Before the first capture

Ask the owner, one question each, before the work that depends on it:

- Shot 1 keeps the mistake rings it was picked with, while all other art
  shows exercises done right: keep it so?
- The custom product page "Gym log" leads with the set panel, which the
  eight do not have: add a ninth shot of the workout's set panel, or lead
  with the lock screen and Strength?

## Capture, per language

One simulator at a time, as the forge's rules say: no other app's device
check or capture runs meanwhile. From the app root, on this branch
merged with main:

1. `flutter build ios --simulator --debug`. The debug build serves every
   language: its fake store grants Premium, and only a debug build has the
   capture mode. Once per simulator: Settings › Wallpaper, a dark navy
   Color wallpaper.
2. `SIM=<udid> tool/store/capture.sh --install <lang>...` (or `all`): a
   reboot when the language changes, a launch in capture mode (the shots
   asked for go into the app's `Documents/store_capture/run`, which the app
   takes before `runApp`; without it within 20 s the script stops), the seed
   when the app asks for it (`prep_user.sh`), then each shot, each checked
   for the DEBUG ribbon. The lock screens follow as a group of their own,
   every language again: at each the script waits; press LOCK with the
   simulator tool, then `touch build/store/locked`; it captures once the
   program's real rest is under 1:00. Tap Allow on the first lock's Live
   Activities question, once. About 5–6 minutes a language. `--shots a,b`
   takes some shots only.
3. The bug hunt, the owner's wish: look at every raw capture, not only the
   composed eight: text clipped, overlapping or left in English, wrong
   plurals, dates, numbers or units, a layout not mirrored in ar and he,
   data missing from a card, and any unexpected line in the app's log
   (`xcrun simctl spawn <udid> log stream --predicate 'process == "Runner"'`
   beside the run). Each bug found goes into the run's report. A bug is
   fixed in a PR of its own from main; once it is merged, merge main into
   this branch, build again and retake the shots it touched. The fix also
   reaches the store build: a new build from main is uploaded with
   `tools/ios_upload.sh` and attached to 1.1.0 in place of the current one
   (the item Sending 1.1.0 again of `SPEC.md` › An agent can do now).
4. `python3 tool/store/compose.py <lang>` and look at all eight at full
   size: a card off its source, a row cut through its text, a tip or a
   dialog in view. A wrong card box goes into `crops.json` (`calendar.0` and
   `calendar.1` for the calendar's two cards). `compose.py` refuses a
   capture with the ribbon.
5. Captions change only with `python3 tool/store/check_captions.py`
   passing (about 70 s), in the address and terms of `spec/languages.md` and
   the app's ARB files.

Then commit the captures and the composed set to this branch, delete the old
captures no shot uses any more (`body.png`, `logger.png`), take PR 402 out
of draft and let it merge.

## The calendar shot

The seed (`tool/src/demo_seed.dart`) writes eight weeks up to today: a
workout on every training day, cardio on two rest days a week, nothing
missed, today planned; the capture mode adds one Apple Health ride two days
ago (`lib/app/store_capture/capture_health.dart`). A month only fills up as
its days pass, so in the first half of a month the capture mode shows last
month, whole (`calendarShowsLastMonth`): any date works, no waiting. Last
month's list holds its weeks, without today's planned day.

## Upload

Version 1.1.0 was taken back from review and is editable;
`tools/asc_screenshots.py` finds it by itself and replaces each locale's set.

1. iPhone: `APP_ID=<app id> tool/store/upload.sh --dry-run all`, then the
   same without `--dry-run`. It refuses a language without this set's eight.
2. iPhone Duo (below): `python3 ../../tools/asc_screenshots.py <app id>
   APP_IPHONE_DUO en-US store/screenshots/en/duo/*.png`.
3. Custom product pages (`store/custom_product_pages.json`, three drafts):
   each page's screenshots in its `lead_screenshots` order first, then the
   rest of the eight: Strength program 5, 4, 6, then 1, 2, 3, 7, 8;
   3D exercise guide 1, 3, then 2, 4, 5, 6, 7, 8; Gym log as the owner
   answers above. `asc_screenshots.py` takes only the version's sets:
   a page's sets need it extended (a Forge PR) or the website. Submit the
   pages after the screenshots.
4. Then the item Sending 1.1.0 again of `SPEC.md` › An agent can do now,
   well before 7 January 2027, the date of the featuring nomination.

Separately:

- The header and search image (`store/creative/header.png`, `search.png`)
  go in as their own submission, not with 1.1.0: App Store Connect › Asset
  Library holds the draft; Apple takes no third submission while two are in
  review. Today's approved ones stay until then.
- The nine Play feature graphics (`store/screenshots/<lang>/feature_graphic.png`,
  de en es fr it ja ko pt tr) wait for Google's review of the closed test
  (`SPEC.md` › Waits outside); the Play API's `edits.images` takes them
  (`featureGraphic`), with no tool for it in `tools/` yet.
- `promo_yearly.png` and `promo_monthly.png` are the subscriptions' images,
  already waiting for review.

## Never run yet

Written without a simulator: `capture.sh`, the run file, the seed request,
the lock step, Today scrolled so Recovery shows whole, the calendar's two
cards (`calendar_boxes` in `compose.py` was tuned on a drawing of the page,
not on a capture), last month on the calendar, the Apple Health ride, the
DEBUG banner override and `upload.sh`. Every capture in git is older and
shows the ribbon, so `compose.py` refuses them until they are taken again.

The first run, each step looked at before the next:

1. Build, then `capture.sh --install --shots plan,today en`. If the script
   says the app did not enter capture mode, the installed build is not this
   branch's debug build. A debug build started by `simctl launch`, without
   `flutter run`, is itself untried: a white screen that stays is that.
2. The other shots of en, then `--shots lock en`.
3. `compose.py en`: the calendar's cards on their sources, its list cut at
   a divider, no legend under the month.
4. de (long words), ar (right to left), ja (a third script), then `all`.

## Traps

- This week's list puts today and the days to come first, so the Apple
  Health ride is in the enlarged rows on some weekdays only; it is always a
  cardio mark on the month.
- The ribbon check counts the ribbon's red in the top right 220x220 of a
  capture; a red status bar icon there would trip it.
- The seed builds its week from today's weekday and leaves two days ago free
  of cardio for the ride; shot 3's body (`tool/store/render_volume_test.dart`)
  holds the sets of one past week, so redraw it if the seed's program
  changes.
- A device check of another app takes the simulator: wait for it, never run
  two.
- `design/canvas/store-screenshots-redesign.html` draws the calendar with a
  missed day: the real data has none.

## iPhone Duo

Five 2853x2007 screenshots of the unfolded inner screen in landscape
(App Store Connect's `APP_IPHONE_DUO` display type), English only for
now: today, benchm, logger, plan, strength, with the iPhone set's
captions. `design/canvas/store-screenshots-duo.html` shows them.

| Path | Holds |
|---|---|
| `store/screenshots/captures_duo/<lang>/` | Inner-screen captures, 2853x2007: `today`, `exercise_bench`, `logger`, `program` (the Programs tab), `progress` (the Progress tab) |
| `store/screenshots/<lang>/duo/` | The finished screenshots, `NN_<screen>.png` |
| `tool/store/compose_duo.py` | Captures + captions → finished screenshots; fills the status column at the right edge with the page's ground and draws its own status pill |

1. On the iPhone Duo simulator, in the closed posture, a seeded Premium
   guest: `SIM=<udid> tool/store/capture.sh --install --shots plan <lang>`
   (untried on the Duo), then open it (`set_posture open`). A first open
   can stay black: close and open again.
2. `xcrun simctl io <udid> screenshot` takes the outer screen. Take the
   inner one by its display: `xcrun simctl io <udid> enumerate` lists the
   port whose default size is 2007x2853; pass its UUID as `--display`.
3. Captures, each tip dismissed: `today` (Today); `program` (Programs);
   `progress` (Progress); `exercise_bench` (Exercises, search, Barbell
   Bench Press, then the play button of "Flaring the elbows" so the
   model marks it); `logger` (Today, Start, "Not now" to the rest alert,
   both warm-ups logged).
4. `python3 tool/store/compose_duo.py <lang>` and look at all five.
5. Upload: step 2 of Upload above.

## Afterwards

Put the simulator's language back, delete `build/` and the worktree's
`DerivedData/Runner-*` entry.
