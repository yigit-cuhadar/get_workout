# Store screenshots

The eight 1320x2868 App Store and Google Play screenshots per language, as
`design/canvas/store-screenshots-next.html` direction A draws them. Order:
benchm, strength, sets, logger, plan, today, body, lock.

| Path | Holds |
|---|---|
| `store/screenshots/captures/<lang>/` | Simulator captures, 1206x2622 (iPhone 17): `exercise_bench`, `strength`, `volume`, `logger`, `plan`, `today`, `body`, `lock` |
| `store/screenshots/<lang>/` | The finished screenshots, `NN_<screen>.png` |
| `tool/store/compose.py` | Captures + captions → finished screenshots (headless Chrome) |
| `tool/store/captions.json` | Caption, subline and pill per language and screen |
| `tool/store/crops.json` | Per-language crop boxes that override the defaults (optional; the plan card is found by itself) |
| `tool/store/feature.py` | The 1024x500 Play feature graphic, `store/screenshots/<lang>/feature_graphic.png`, from the Play short description and the two figures |
| `tool/store/figures/` | The first screenshot's figure (`render_mistake_test.dart`) and the third's body (`render_volume_test.dart`), never captures |
| `tool/store/set_lang.sh` | Simulator language, reboot, clean status bar, fresh install |
| `tool/store/prep_user.sh` | Demo data for a guest on getworkout-dev, minus the onboarding's weigh-in |

## Per language

The debug build (`flutter build ios --simulator --debug`) is used: its fake
store grants Premium from the paywall's trial button. Its DEBUG banner sits
in the status bar, which `compose.py` drops. Typing is not used; every step
is a tap. Points below are in the simulator tool's tap space for the
iPhone 17, 721x1568 (a screenshot's own pixels); check them on a
screenshot, since longer languages wrap.

1. `SIM=<udid> tool/store/set_lang.sh <lang> <locale>` (es es_ES, fr fr_FR,
   pt pt_BR, it it_IT, ja ja_JP, ko ko_KR), then
   `xcrun simctl launch booted com.getworkout.app`; a debug start takes
   about 35 s, the first after a reboot up to a minute.
2. Onboarding: Start; goal muscle gain (2nd option); obstacle "didn't know
   what to do" (1st); level intermediate; 4 days; full gym; male; defaults
   for the rest. Continue is at (360,1430).
3. The plan page: capture `plan`.
4. Start the plan (360,1341), Next ×3 (360,1435), reminders "Not now" and
   Health "Skip" (360,1439).
5. Paywall: tap the trial button (360,1295; ko 360,1320) for Premium.
6. The newest guest's uid (Identity Toolkit `accounts:query`, sorted by
   `CREATED_AT` descending, with `tools/google_token.sh`), then
   `tool/store/prep_user.sh <uid>`; terminate, relaunch, wait 35 s.
7. Captures (`xcrun simctl io booted screenshot`), dismissing each tip:
   - `today`: the Today tab.
   - `exercise_bench`: Exercises tab, tap search (359,244) for the list,
     Barbell Bench Press (295,568) twice: the first tap closes the
     keyboard. If the list stops reacting, relaunch.
   - `strength`: Progress, scroll, Strength header, Barbell Bench Press
     (last done Dec 7), the 6-month range (278,362).
   - `volume`: Weekly volume card. `body`: Body card.
   - `logger`: Today, "Start Upper 1 early" (360,648); allow the rest
     notice and the iOS prompt, tap start again, dismiss the tip, log
     the two warm-ups (360,1426).
   - `lock`: log one more set, LOCK; the lock screen asks once to allow
     Live Activities (517,1258); capture once the rest timer is under
     1:00 (above it shows "M:--"), about 95 s later. Do it while the
     machine is idle and without rebooting the simulator in between: under
     heavy load SpringBoard froze, and after a reboot no Live Activity
     appeared and the lock clock showed the real time. A fresh install
     brings the activity back; the clock can then be pasted from another
     language's `lock` capture (same wallpaper, y 370–690).
8. `python3 tool/store/compose.py <lang>` and check all eight on a contact
   sheet: crops, wrapped captions, no tip or dialog in view. It blanks the
   app's own model behind the `benchm` figure.
9. `python3 tool/store/feature.py <lang>` for the Play feature graphic.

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

1. On the iPhone Duo simulator, onboarding and `prep_user.sh` as steps
   1–6 above (in the closed posture; tap points differ from the iPhone
   17's, so check them on a screenshot), then open it (`set_posture
   open`). A first open can stay black: close and open again.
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
