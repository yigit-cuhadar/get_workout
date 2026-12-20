# Store screenshots

GetWorkout's store images: the eight iPhone screenshots in every app
language, the iPhone Duo set, the Play feature graphics, and the language-free
product page header, search image and promotion images. Everything here runs
from this file and the repo; `LOCAL.md` holds the app id, the iOS
simulator's UDID and how credentials are reached.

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
| 8 | lock | `lock` | The rest timer's Live Activity on a lock screen `compose.py` draws: dark navy wallpaper, the date and 9:41 in the language's own format |

Every store image is free of the DEBUG ribbon. Shot 1 keeps its mistake
rings: the owner approved that picture, form check is its subject. Every
other figure shows its exercise done right, with no rings
(`tool/store/figures/lineup_*.png`).

## Languages

All 33 app languages of `spec/languages.md` get their own set, ar and he
right to left, the status bar `compose.py` draws on the phone included, as
iOS mirrors its own. App Store locales without an app language of their own reuse
one: en-GB, en-AU, en-CA and the 11 store-only locales (bn-BD, gu-IN, kn-IN,
ml-IN, mr-IN, or-IN, pa-IN, ta-IN, te-IN, ur-PK, sl-SI: store text only) the
English set, es-MX the Spanish, fr-CA the French, pt-PT the Portuguese.
`tool/store/upload.sh` holds that mapping.

## Files

| Path | Holds |
|---|---|
| `store/screenshots/captures/<lang>/` | Simulator captures, 1206x2622 (iPhone 16 Pro or 17), named by the capture column above |
| `store/screenshots/<lang>/` | The finished screenshots `NN_<screen>.png`, and `feature_graphic.png` for Play |
| `lib/app/store_capture/` | The app's capture mode, debug builds only, started by the `run` file `capture.sh` leaves in the app's Documents |
| `tool/store/capture.sh` | The unattended captures: language, launch in capture mode, seed, every shot |
| `tool/store/simlock.m`, `simlock.plist` | Locks the simulator from inside for `capture.sh` (SpringBoard's private lock service, with the entitlement it asks for) |
| `tool/store/prep_user.sh`, `tool/seed_demo.dart` | The demo account on getworkout-dev, seeded when the app asks, its program and workouts named in the capture's language as the app stores them |
| `tool/store/compose.py` | Captures + captions → finished screenshots (headless Chrome); `--ribbon` checks captures |
| `tool/store/captions.json` | Caption, subline and pill per app language and screen |
| `tool/store/check_captions.py` | Fails when a caption is missing, takes three lines, ends in a lone word, or a line of it ends in a short word or inside a compound |
| `tool/store/crops.json` | Per-language card boxes that override the ones `compose.py` finds |
| `tool/store/upload.sh` | The eight to every App Store locale of the version or of a custom product page, with the forge's `tools/asc_screenshots.py` |
| `tool/store/feature.py` | The 1024x500 Play feature graphic of a language |
| `tool/store/creative.py` | `store/creative/`: header, search image and promotion images, one set for all languages |
| `tool/store/figures/` | Figures drawn off screen from the app's model by `tool/store/render_mistake_test.dart` (shot 1), `render_volume_test.dart` (shot 3) and `render_figures_test.dart` (the lineup) |

## Capture, per language

One simulator at a time, as the forge's rules say: no other app's device
check or capture runs meanwhile. From the app root, in a worktree of a
branch from main:

1. `flutter build ios --simulator --debug`. The debug build serves every
   language: its fake store grants Premium, and only a debug build has the
   capture mode.
2. `SIM=<udid> tool/store/capture.sh --install <lang>...` (or `all`): a
   reboot when the language changes, a launch in capture mode (the shots
   asked for go into the app's `Documents/store_capture/run`, which the app
   takes before `runApp`; without it within 20 s the script stops), the seed
   when the app asks for it (`prep_user.sh`, tried three times), then each
   shot, each checked for the DEBUG ribbon. The lock screens follow as a
   group of their own, every language again: the app starts today's workout
   and shortens the rest after its first working set to 90 s or less, the
   script locks the simulator with `tool/store/simlock.m` (built once into
   `build/store/`), captures with 55 s of rest left and shuts the simulator
   down, the only way to unlock it; the next capture boots it. Where simlock
   fails the script says so and waits: lock by hand (the side button), then
   `touch build/store/locked`. Four to six minutes a language, by the
   connection. `--shots a,b` takes some shots only.

   After a first install (the app was not on the simulator) iOS asks about
   the app's Live Activities on the first two lock screens (Allow, then
   Always Allow), and a capture taken with the question in view is refused
   by `compose.py`. So before the languages:
   `REST_LEFT=12 SIM=<udid> tool/store/capture.sh --shots lock en` twice,
   tapping the right-hand answer each time in the minute it leaves, then
   once more without `REST_LEFT`. The answer survives the shutdowns, the
   language changes and an `--install` over the app.
3. The bug hunt, the owner's wish: look at every raw capture, not only the
   composed eight: text clipped, overlapping or left in English, wrong
   plurals, dates, numbers or units, a layout not mirrored in ar and he,
   data missing from a card, and any unexpected line in the app's log
   (after the run, on the booted simulator: `xcrun simctl spawn <udid> log
   show --start '<the run's start>' --predicate 'process == "Runner"'`; a
   stream beside the run ends at each shutdown). Each bug found goes into
   the run's report. A bug is
   fixed in a PR of its own from main; once it is merged, merge main into
   the captures' branch, build again and retake the shots it touched. The fix also
   reaches the store build: a new build from main is uploaded with
   `tools/ios_upload.sh` and attached to the version in place of the current
   one (the forge's `workflow/release.md`).
4. `python3 tool/store/compose.py <lang>` and look at all eight at full
   size: a card off its source, a row cut through its text, a tip or a
   dialog in view. A wrong card box goes into `crops.json` (`calendar.0` and
   `calendar.1` for the calendar's two cards). `compose.py` refuses a
   capture with the ribbon and a lock screen whose rest shows a minute or
   more, and fails, after writing the set, naming each screen whose cards
   do not fit or reach into the caption. It leaves no line of text cut: the row that the tab bar or the
   plan's button bar cuts is painted over with its card's ground on every
   screen, and so is the row that the enlarged card's edge cuts on the
   calendar, the plan and Today (`under`, `over` in `SCREENS`).
5. Captions change only with `python3 tool/store/check_captions.py`
   passing (about 70 s), in the address and terms of `spec/languages.md` and
   the app's ARB files. `captions.json` holds plain text: `compose.py`
   balances every headline and subline, but English's first three
   headlines, whose breaks the owner approved as drawn; a Thai headline
   breaks only at the caption's spaces, and a Japanese one drops the "・" a
   line would end with. No line ends in a word of one or two letters or
   inside a compound with a hyphen (not in ja, ko, zh, th and hi); a phrase
   that must stay on one line besides goes into `KEEP` in `compose.py`, a
   short word that closes what is before it into `TRAILS`. A
   headline that this pushes to a third line is set smaller, to 27 px of
   its 31 at most; `check_captions.py` names those.

Then the captures and the composed sets go into one PR, as any change does.

## The calendar shot

The seed (`tool/src/demo_seed.dart`) writes eight weeks up to today: a
workout on every training day, cardio on two rest days a week, nothing
missed, today planned; the capture mode adds one Apple Health ride two days
ago, the week's rest day the seed leaves without cardio
(`lib/app/store_capture/capture_health.dart`). A month only fills up as
its days pass, so in the first half of a month the capture mode shows last
month, whole (`calendarShowsLastMonth`): any date works, no waiting. Last
month's list holds its weeks, without today's planned day.

## Upload

`tools/asc_screenshots.py` (the forge's; its usage text, at the top of the
file, is the reference) finds the app's version that can still change, or a
custom product page by its name, and replaces each locale's set in the order
given. A version or a page inside a review submission is not one it finds,
and ready for or in review its screenshots are locked: to change them its
item leaves the submission first (the forge's `workflow/release.md` has the
steps for one already sent). Version 1.1.0 and the three pages that have an
`id` in `store/custom_product_pages.json` are in App Review with the sets of
this file. `APP_ID` is in `LOCAL.md`. Each command with `--dry-run` first: it reads App
Store Connect and prints what would change, changing nothing. `upload.sh`
refuses a language without this set's eight.

1. iPhone, every locale of the version:
   `APP_ID=<app id> tool/store/upload.sh --dry-run all`, then without
   `--dry-run`.
2. iPhone Duo, en-US only, the set already in git (below):
   `python3 ../../tools/asc_screenshots.py --dry-run <app id> APP_IPHONE_DUO
   en-US store/screenshots/en/duo/*.png`, then without `--dry-run`.
3. Custom product pages that exist (those with an `id` in
   `store/custom_product_pages.json`), every locale, in the page's
   `screenshots` order (the owner's: Gym log leads with sets, then the
   calendar; there is no ninth shot): `APP_ID=<app id> tool/store/upload.sh
   --dry-run --page "<page name>" all`, then without `--dry-run`. A page goes
   into a review submission after its screenshots.
4. The existing pages' search keywords, the JSON's `keywords`, once the
   version the JSON's `_about` names is live: `python3
   ../../tools/asc_pages.py --dry-run <app id>
   store/custom_product_pages.json "Strength program" "3D exercise guide"
   "Gym log"`, then without `--dry-run`. Always with the page names: without
   them the tool also creates every page that has no `id`. It makes each
   locale's keywords the JSON's and removes the others; a term Apple does
   not take yet (it takes only the live version's keyword field) is skipped
   and named. Not while a page is in review: its keywords are locked.
5. A page without an `id` does not exist yet and is created only on the
   owner's word, after 1.1.0 is live: the command of step 4 with that
   page's name alone creates it with its promotional text in every locale
   and the keywords Apple takes. Its `id` then goes into the JSON, its
   screenshots go in as in step 3, and its name joins step 4's command.

Every target is read back afterwards: each locale's set in the given order,
every screenshot `COMPLETE`.

Separately:

- The header and search image (`store/creative/header.png`, `search.png`)
  are in the Asset Library (uploaded on the website) and set on version
  1.1.0's product page in English (U.S.); every other locale uses it. They
  are in App Review with 1.1.0; the approved ones stay in use until it is
  live.
- The nine Play feature graphics (`store/screenshots/<lang>/feature_graphic.png`,
  de en es fr it ja ko pt tr) wait for Google's review of the closed test
  (`SPEC.md` › Waits outside); the Play API's `edits.images` takes them
  (`featureGraphic`), with no tool for it in `tools/` yet.
- `promo_yearly.png` and `promo_monthly.png` are the subscriptions' images,
  in review with their promoted purchases.

## Traps

- Two paths have never run: `capture.sh all` in one call (thirty-two
  languages was the most) and last month on the calendar (a day before the
  15th). Watch the first of each.
- `upload.sh` takes about 50 seconds a locale, some 45 minutes for one
  target's 50. `asc_screenshots.py` does not try a failed write again:
  `upload.sh` names the locales that failed at its end, and running their
  languages again replaces those sets whole.
- This week's list puts today and the days to come first, so the Apple
  Health ride is in the enlarged rows on some weekdays only; it is always a
  cardio mark on the month.
- The ribbon check counts the ribbon's red in the top right 220x220 of a
  capture; a red status bar icon there would trip it.
- The seed builds its week from today's weekday: Upper 1 yesterday (Recovery
  reads the last three days, so an older last workout leaves the card all
  green), today's Lower 1 planned. Shot 3's body
  (`tool/store/render_volume_test.dart`) holds the sets of one past week,
  so redraw it if the seed's program changes; the capture mode shows last
  week on that page, whole on every weekday.
- The Recovery card's colours fade through the day: a capture in the
  evening shows less red than one in the morning.
- `simctl io screenshot` cannot replace a file git wrote (NSCocoaErrorDomain
  513); `capture.sh` deletes the old capture first.
- Xcode's HID client (idb's way to press buttons) reaches no button on
  Xcode 27, and the simulator has no wallpaper setting; hence simlock and
  the drawn lock screen. The drawn date and time come from Chrome's `Intl`,
  not from iOS: compare them with the raw `lock.png` in a new language.
  Arabic's is drawn in the Gregorian calendar; the simulator's own shows
  the Hijri date.
- The rest's Live Activity outlives the shutdown that unlocks. At the next
  boot `liveactivitiesd` starts the app in the background for it ("Activity
  started") beside its renderer; both starve while the simulator boots and
  FrontBoard kills them after 30 s: "Runner quit unexpectedly" and
  "WidgetRenderer_Activities quit unexpectedly" on the Mac. Ending the app
  before the shutdown does not help, as the activity is what brings it
  back, so `capture.sh` deletes the activity from the shut-down simulator's
  `Library/sessionkitd/liveactivitiesd.sql`; the answer to the Live
  Activities prompt is in a preferences file and stays.
- The lock capture leaves its workout open: the shutdown that unlocks gives
  the app no turn. The next capture throws it away; four hours later it has
  ended itself and is stored at the next launch, so `prep_user.sh` drops the
  guest's workouts that are not the demo's and the capture mode closes the
  bar of its summary.
- A lock capture can come out without the Live Activity when its extension
  starts too slowly on a busy machine; `compose.py` then stops with "no
  Live Activity on the lock screen": take that language's lock again
  (`--shots lock`).
- Another app's notification on the simulator comes down over a capture as
  a banner, then stays on the lock screen under the Live Activity (it shows
  only while one is there). The drawn lock screen leaves it out, the raw
  `lock.png` keeps it: clear it on the lock screen during a rest and take
  those captures again.
- The plan shot waits a fixed time for the plan page; when the suggestion
  arrives late the capture holds the "Building your plan" stage: take it
  again (`--shots plan`).
- iOS drops the comma `Intl` writes in the lock date, starts it with a
  capital in some languages only and writes a few its own way ("ds 1 gen."
  for `Intl`'s "ds., 1 de gen."): `compose.py`'s `DATE_UPPER` and
  `DATE_TEXT`, found by comparing each language's capture with its drawing.
- Of several rest changes sent at once the lock screen can keep an earlier
  one ("2:22" or "2:07" on the card), so the capture mode shortens the rest
  one step a second. `compose.py` still reads the timer's minutes digit and
  stops with "the lock screen shows a minute or more of rest": take that
  language's lock again (`--shots lock`).
- Today is captured with its list at the top, so the workout card shows
  whole under the title; the capture scrolls only where the Recovery card's
  last line would be under the tab bar. Its enlarged card is not centred on
  its source like the others: it ends near the phone's end, over the tab
  bar, as drawn (`foot` in `SCREENS`), and where a second line of text makes
  it taller it is drawn a step narrower until it clears the workout card's
  button.
- The figure over shots 1 and 3 hides part of the text under it. A word
  that goes under a leg stays; what is left beside the leg narrower than
  its line is high (a letter, a sliver of one, the "1" of "10") is painted
  out. In ar and he the body of shot 3 stands a few points left of the
  centre where its leg would cut the card title's last word.
- A card's ground is read at its leading padding (column 40 of the 720
  space, 680 in ar and he): the trailing one can hold a chevron.
- Headless Chrome can end in an error after it wrote the picture (its
  teardown watchdog, while the simulator keeps the machine busy);
  `compose.py` goes by the file.
- A device check of another app takes the simulator: wait for it, never run
  two.
- On the first day of a language's week (a Sunday in pt, a Saturday in ar)
  the week has no workout yet: the body shot shows "no sets this week"
  under its card and the calendar's second card is a planned workout, not a
  finished one. Any other day gives the fuller pictures.
- `design/canvas/store-screenshots-redesign.html` draws the calendar with a
  missed day: the real data has none.

## iPhone Duo

Five 2853x2007 screenshots of the unfolded inner screen in landscape
(App Store Connect's `APP_IPHONE_DUO` display type), English only: today,
benchm, logger, plan, strength, with the iPhone set's captions, in
`store/screenshots/en/duo/` (`design/canvas/store-screenshots-duo.html`
shows them). They are final: only this set is uploaded (step 2 of Upload),
and nothing is captured on the Duo simulator again, since the owner does not
want its runtime used. `store/screenshots/captures_duo/en/` and
`tool/store/compose_duo.py` are what made them.

## Afterwards

Put the simulator's language back, delete `build/` and the worktree's
`DerivedData/Runner-*` entry.
