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
| `tool/store/crops.json` | Per-language crop boxes where text wraps differently (optional) |
| `tool/store/figures/` | The first screenshot's figure (`render_mistake_test.dart`) and the third's body (`render_volume_test.dart`), never captures |
| `tool/store/set_lang.sh` | Simulator language, reboot, clean status bar, fresh install |
| `tool/store/prep_user.sh` | Demo data for a guest on getworkout-dev, minus the onboarding's weigh-in |

## Per language

The debug build (`flutter build ios --simulator --debug`) is used: its fake
store grants Premium from the paywall's trial button. Its DEBUG banner sits
in the status bar, which `compose.py` drops. Typing is not used; every step
is a tap. Points below are the iPhone 17's 402x874; check them on a
screenshot, since longer languages wrap.

1. `SIM=<udid> tool/store/set_lang.sh <lang> <locale>` (es es_ES, fr fr_FR,
   pt-BR pt_BR, it it_IT, ja ja_JP, ko ko_KR), then
   `xcrun simctl launch booted com.getworkout.app`; a debug start takes
   about 35 s.
2. Onboarding: Start; goal muscle gain (2nd option); obstacle "didn't know
   what to do" (1st); level intermediate; 4 days; full gym; male; defaults
   for the rest. Continue is at (200,797).
3. The plan page: capture `plan`.
4. Start the plan (200,748), Next ×3, reminders "Not now", Health "Skip".
5. Paywall: tap the trial button (≈(200,709-721)) for Premium.
6. The newest guest's uid (Identity Toolkit `accounts:query`, sorted by
   `CREATED_AT` descending, with `tools/google_token.sh`), then
   `tool/store/prep_user.sh <uid>`; terminate, relaunch, wait 35 s.
7. Captures (`xcrun simctl io booted screenshot`), dismissing each tip:
   - `today`: the Today tab.
   - `exercise_bench`: Exercises tab, tap search (200,136) for the list,
     Barbell Bench Press. If the list stops reacting, relaunch.
   - `strength`: Progress, scroll, Strength header, Barbell Bench Press
     (last done Dec 7), the 6-month range (155,202).
   - `volume`: Weekly volume card. `body`: Body card.
   - `logger`: Today, "Start Upper 1 early" (200,362); allow the rest
     notice and the iOS prompt, tap start again, dismiss the tip, log
     the two warm-ups (200,794).
   - `lock`: log one more set, LOCK; allow Live Activities when asked;
     capture once the rest timer is under 1:00 (above it shows "M:--").
8. `python3 tool/store/compose.py <lang>` and check all eight on a contact
   sheet: crops, wrapped captions, no tip or dialog in view.

## Afterwards

Put the simulator's language back, delete `build/` and the worktree's
`DerivedData/Runner-*` entry.
