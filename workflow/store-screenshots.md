# Store screenshots

The eight 1320x2868 App Store and Google Play screenshots per language, as
`design/canvas/store-screenshots-redesign.html` draws them (row 0 and the
picks 4C, 5C, 6B, 7B, 8B). Order: benchm, strength, sets, calendar, plan,
today, body, lock.

| Path | Holds |
|---|---|
| `store/screenshots/captures/<lang>/` | Simulator captures, 1206x2622 (iPhone 17): `exercise_bench`, `strength`, `volume`, `calendar`, `plan`, `today`, `progress`, `lock` |
| `store/screenshots/<lang>/` | The finished screenshots, `NN_<screen>.png` |
| `tool/store/capture.sh` | The unattended captures: language, launch in capture mode, seed, every shot |
| `lib/app/store_capture/` | The app's capture mode, debug builds only, started by the `run` file `capture.sh` leaves in the app's Documents |
| `tool/store/compose.py` | Captures + captions → finished screenshots (headless Chrome) |
| `tool/store/captions.json` | Caption, subline and pill per app language and screen |
| `tool/store/check_captions.py` | Fails when a caption is missing or a headline or subline takes three lines |
| `tool/store/crops.json` | Per-language card boxes that override the ones `compose.py` finds |
| `tool/store/feature.py` | The 1024x500 Play feature graphic, `store/screenshots/<lang>/feature_graphic.png` |
| `tool/store/creative.py` | `store/creative/`: product page header, search image and promotion images, one text-free set for all languages |
| `tool/store/figures/` | Figures drawn off screen from the app's model, never captures: `render_mistake_test.dart`, `render_volume_test.dart`, `render_figures_test.dart` |
| `tool/store/set_lang.sh`, `prep_user.sh` | Simulator language; demo data for a guest on getworkout-dev |

## Captions

New or changed text goes into every language of `captions.json`, in the
address and terms of `spec/languages.md` and the app's ARB files; then
`python3 tool/store/check_captions.py` must pass. ar and he are set right
to left; the scripts Geist lacks use macOS's fonts (`compose.py`
`SCRIPT_FONT`), Chinese in its region's glyphs.

## Per language

The debug build (`flutter build ios --simulator --debug`) serves every
language: its fake store grants Premium, and only a debug build has the
capture mode. Once per simulator: set a dark navy Color wallpaper for the
lock screen (Settings › Wallpaper; the set's 8B look).

1. `SIM=<udid> tool/store/capture.sh --install <lang>...` (or `all`): a
   reboot when the language changes, the capture mode, the seed when the
   app asks for it (`prep_user.sh`), then each shot; the lock screens
   follow as a group of their own, every language again. At each lock the
   script waits: press LOCK with the simulator tool, then `touch
   build/store/locked`; it captures once the program's real rest is under
   1:00. Tap Allow on the first lock's Live Activities question, once.
   About 5–6 minutes a language, the lock's wait for the rest included.
   `--shots a,b` takes some shots only. The calendar's month fills up as
   the month goes on: early in a month it holds mostly planned days. Its
   Apple Health ride is the capture mode's own (`lib/app/store_capture/capture_health.dart`),
   two days ago. The capture mode hides the DEBUG banner; `capture.sh` and
   `compose.py` refuse a capture that shows its red ribbon.
2. `python3 tool/store/compose.py <lang>` and check all eight on a contact
   sheet: a card that is not on its source, a tip or a dialog in view. A
   wrong card box goes into `crops.json`.
3. `python3 tool/store/feature.py <lang>` for the Play feature graphic.

Untried on the simulator yet: the capture mode as a whole, its lock step,
Today scrolled so Recovery shows whole and the calendar's two cards. Until a language has new
captures its old set stays as it is.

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
   (untried on the Duo), then open it (`set_posture open`). A first open can stay black: close and open again.
2. `xcrun simctl io <udid> screenshot` takes the outer screen. Take the
   inner one by its display: `xcrun simctl io <udid> enumerate` lists the
   port whose default size is 2007x2853; pass its UUID as `--display`.
3. Captures, each tip dismissed: `today` (Today); `program` (Programs);
   `progress` (Progress); `exercise_bench` (Exercises, search, Barbell
   Bench Press, then the play button of "Flaring the elbows" so the
   model marks it); `logger` (Today, Start, "Not now" to the rest alert,
   both warm-ups logged).
4. `python3 tool/store/compose_duo.py <lang>` and look at all five.
5. Upload to the editable version, once there is one:
   `tools/asc_screenshots.py <app id> APP_IPHONE_DUO en-US
   apps/get_workout/store/screenshots/en/duo/*.png` from the forge root.

## Afterwards

Put the simulator's language back, delete `build/` and the worktree's
`DerivedData/Runner-*` entry.
