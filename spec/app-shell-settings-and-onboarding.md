# App shell, settings and onboarding


- **Sex question with body models**: onboarding and Your profile › Sex share
  one question showing both body models. Every body-model screen shows the
  user's: female if answered female, male otherwise. Blender sources:
  `design/models/*.blend`.
- **Navigation**: five tabs, Today / Programs / Exercises / Progress /
  Profile, each a shell branch with its own stack, kept alive, built on
  first show. "Add to program" pushes the builder in its exercise's tab; a
  custom exercise's edit form opens in the Exercises tab from anywhere. The
  active workout is full-screen over the tabs and minimizes to a bar above
  them on ⌄, back, or a drag down on the grabber or header. Tapping the open
  tab returns to its first page as back would.
  - A `go` (link, notification tap) replaces its tab's stack (tab = first
    path segment), but a page with unsaved changes (program builder, custom
    exercise form, workout edit, measurement day) is never dropped silently:
    one router guard (`lib/app/routed_unsaved_changes.dart`) brings it up (workout
    or paywall over the tabs put away, workout staying in its bar) and asks
    with the page's own discard prompt: keep editing stays, discard redoes
    the navigation. Pages without changes, other tabs' stacks, pushes and
    tab switches are left alone. Back and the guard share one prompt per
    page, so nothing asks twice.
- **Navigation gestures**: every pushed page is `AppPage`
  (`lib/core/pages.dart`): on iOS the Cupertino slide with edge back swipe.
  Every pushed route needs a `pageBuilder`: go_router's page for a plain
  `builder` route has no transition and no swipe here. Tab roots and start
  pages (splash, retry, onboarding, suggested program) have no transition.
  Pages over the flow (paywall, the exercise picker's Add form) are an iOS
  sheet (`SheetPage`) closed by a drag down, from its list's top too, and
  keep a close button; on Android a full-screen dialog. A page refusing to
  pop (unsaved changes) still follows the edge swipe; released past the
  threshold it springs back and its own prompt asks, as back does.
- **Profile tab**: one page: account header, Premium card, Your profile,
  settings groups (Units, Workout, Reminders, Connected apps, Appearance),
  Privacy and, in debug on the fake store, the Fake store rows. Every change
  saves at once; a failed save shows a snackbar.
  - An Apple relay address (`@privaterelay.appleid.com`) is never shown: a
    named user shows the name alone; no name and no other address, signed
    in with Apple, shows as an Apple account.
  - A guest's header opens the guest account sheet (`forge_auth`); its email
    choice opens Sign in in create mode, which links the guest.
  - Premium card: paywall for free, Manage subscription for a subscriber
    (trial, renewing, ending, payment problem); lifetime or granted Premium
    and unknown status get no action.
  - Rest sound (`settings.restTimer.alert`): a rest reaching zero in the app
    plays `assets/sounds/rest_chime.wav` (generated, no licence), mixed with
    other audio, silent in silent mode. The rest notification sounds the
    same via one Android channel per choice (`rest_chime_vibrate`,
    `rest_chime`, `rest_vibrate`, `rest_silent`), since Android fixes a
    channel's sound and vibration; iOS cannot vibrate without sound, so
    Vibrate is silent there. Keep screen on (`settings.keepScreenOn`)
    holds while a workout is in progress.
  - Connected apps: the health store (Apple Health or Health Connect), On /
    Off from step access, re-read on resume; On opens the store's settings,
    Off the Steps page (which explains before asking); hidden without a
    health store.
- **Start and sign in**: the splash shows its slow-start line after 2 s; a
  guest session that cannot start shows the failed splash with Retry. Email
  errors belonging to a field show under it, the rest as one retryable
  error; "Continue as guest" shows only with nobody signed in (never for the
  app's guest). Pushed from Profile or Account (`/profile/account/auth`),
  sign in opens full screen over the tab bar.
- **Units**: stored metric; kg/lb and cm/in chosen by the user. A lifted
  weight matching the user's unit within two decimals was typed in it and
  shows as typed; otherwise it shows rounded, to whole lb (80 kg → 176 lb)
  or half kg (45 lb → 20.5 kg), or two decimals when that would show a
  positive weight as 0. Display only: fields store what is typed, converted
  to kg; an untouched field stores nothing, and typing back the shown number
  keeps its stored kg. Estimated 1RM is computed, so always rounded this
  way; volume, body weight and calculators keep their own formatting.
- **Week start**: one first day of the week app-wide: every weekly view,
  chart, strip and weekday list, the program week plan (and so the done
  days workout reminders know) and the measurement reminder's day. Settings
  → Appearance → "Week starts on": Automatic (default), Monday, Sunday or
  Saturday (`settings.weekStart`, written only when not automatic).
  - Automatic is the phone's region, not the app's language: device locale,
    followed on change. With a region, CLDR's weekData `firstDay` (CLDR 49
    const table; unlisted Monday), e.g. `en_US` Sunday, `ar_EG` Saturday,
    `MV` Friday (only Automatic can give Friday). Without a region, the
    language's first day in intl's date symbols, else Monday.
  - A new week start moves the program week plan once the new week's done
    days arrive, keeping known ones meanwhile, and not while the list shows
    a failure. Only views change: stored dates, program weekdays and
    schedules, `nextDate` and program lengths (counted from start date)
    never depend on it.
- **Language**: Settings → Appearance → "Language": Automatic (default),
  then each app language in its own name, never translated
  (`settings.language`, a code, written only when not automatic; absent or
  unknown = automatic, so per user, automatic while signed out). Automatic
  is the phone's first language the app has, else English. English is first
  only through `preferred-supported-locales` in `l10n.yaml`; without it
  gen_l10n sorts locales and the fallback becomes German.
  - Switches at once, no restart; everything reading the language follows:
    content, the generator's `lang`, dates, numbers, notification,
    lock-screen and self-ended-workout texts. Reminders are written and the
    announcement topic followed in the settings' language, again on change;
    while a signed-in user's settings load nothing is followed.
  - Not routed: Android channel names (made at start, phone's language),
    week start (phone's region), support details' `locale` (phone's).
  - Right to left (ar, he): layout uses directional insets and positions,
    and back and forward arrows mirror; charts do not: their plots, bars
    and end labels run left to right in every language, as their painters
    and taps are physical.
- **Onboarding questions**: a welcome page, then one question per page, all
  ten required: goal, obstacle ("What stopped you before?", five choices),
  level, days per week, equipment, sex, birth year, height, weight, target
  weight. No skipping, no closing summary; the last question's button ends
  the questions. The obstacle is not stored: it lives in memory
  (`OnboardingObstacle`) for the tour and is unknown after a restart.
  - Info pages: Continue on the obstacle, level, days and equipment shows a
    page about the answer in the same frame (counter and Back stay; Back
    returns to the question): what the app does about the obstacle, how
    the level progresses, what that many days give, and the exercises the
    equipment allows (counted from the catalogue once loaded, else without
    a number). Each names the answer ("You said: …") over a title and
    three numbered steps; no paragraph. A step only promises what the app
    does today (the rest timer on the lock screen, reminders at a chosen
    time, records marked, a target from the last sets); one that stops
    being true is reworded in the same change.
  - Sample figures on a stage (welcome, info pages, tour, paywall hero:
    "62.5 kg × 8", the e1RM line) are fixed illustrations per locale
    (`StageSamples`), in the user's weight unit once known, kg before;
    never the user's data.
  - Target weight: while it differs from the weight, a card under the ruler
    estimates the date at the calories calculator's pace (0.5 kg a week
    down, 0.25 up; 1 lb and 0.5 lb for pound users), in whole weeks, marked
    as an estimate (`estimateTargetWeight`). A ruler or wheel must start
  somewhere (170 cm, 70 kg, age 30), so a number question counts as answered
  when shown; target weight follows weight until the user picks one. The
  link to an existing account shows on the welcome page for a guest only.
  In Your profile every answer can be changed but not removed.
  - Equipment: a row picks its set (equipment profiles, see Exercises and
    content); a set's details sheet unticks/ticks single items and picks the
    tuned set. Equipment matching no set selects no row and shows as custom
    equipment with its item count (bodyweight aside), editable in the same
    sheet; items that now match a set select its row; picking a set replaces
    them. The generator's equipment question is the same.
  - After the last question, "plan being prepared" ticks the answers for
    about 3 s and moves on once the recommendation is known or known absent.
    Its lines (`PlanAnswers.preparingLines`): goal, level, equipment with
    its doable exercise count, obstacle, each over what the plan does
    about it, then the program's name ("Choosing your program…" until
    known); an answer missing after a restart drops its line, the
    equipment's too until the exercises are read. The title counts the
    catalogue's exercises once read. The program's muscles fill in on the
    body model as the checklist runs, once its days are read.
    The first choice on the plan page (or, with nothing to suggest, right
    away) goes through a three-page tour, the permission steps and the
    onboarding paywall; a later choice (after the days sheet was closed, a
    save failed) skips the tour and the permissions. The tour's first page
    answers the obstacle and names the answer under its picture; the rest
    follow form, progress, tools (`tourFeatures`). "Plan being prepared"
    runs once, whenever the catalogue arrives.
  - Permission steps after the tour: training-day reminders, only
    while the device does not yet let the app notify (if allowed the step is
    skipped and the reminder unchanged): accepting asks the system and, if
    allowed, turns the workout reminder on at its default time; refused or
    declined moves on silently. Then steps and cardio from the health store,
    where one exists and steps cannot be read yet (never asked, refused, or
    on iOS undetermined): Connect asks where the system still can (never
    asked; Android refused asks again), otherwise opens the store's or app's
    settings; Skip moves on. While a step waits on the system prompt
    neither button takes a tap, so a slow prompt is never asked twice.
  - Plan page: a stage with the program's name, the answers as chips
    (plus Premium on a locked program), its week and three figures
    (`planHeader`): the week places the program's days as the training
    days sheet's default would, each by its name's initials and numbers
    ("U1"); minutes per workout and weeks come from the card, each shown
    only when the card has it; sets a week are the read days' sets summed,
    each day once (Weekly volume's count), shown once the days are read.
    Under it: why it fits (`PlanAnswers.fitLines`: the goal, days and
    equipment set it matches, the level only beside matched days,
    unmatched answers left out, then the obstacle's line), its sets per
    muscle on the body model (main and assisting) and its first day's
    first three exercises with how many more follow; each opens its page
    as a preview (motion, How to do it, Details; no favourite, menu or
    Performance, so nothing leaves onboarding); no
    "Not now". Start this plan asks the training days after the
    onboarding paywall, then saves a copy among the user's programs, starts
    it and lands on Today; an existing copy opens instead. With the days not
    loaded yet it keeps the copy unstarted and opens its page, which starts
    it. See other programs goes to the catalogue. On a
    locked premium program Start this plan opens the paywall: subscribed, it waits
    until it unlocks, then saves and goes on. If the server has not unlocked
    it by the end of the detail cubit's retries (~14 s; the webhook can take
    longer, the fake store never reaches it), or the days cannot load, it
    stops waiting with a snackbar and a tap reads the days again. Closed
    without subscribing, the suggestion is passed like leaving it
    (onboarding completes, Today, nothing saved) without the onboarding
    paywall, since one was just closed.
  - Finishing onboarding logs the weight answer as the first weigh-in, dated
    then, so Body is not empty; nothing if the user already has a weigh-in
    that day, so a retry never adds a second.
- **Days per week recommendation**: the days question tags the days most
  lifters at the user's level train (beginner 3, intermediate 4, advanced
  5). Nothing preselected; a saved answer stays selected. Onboarding uses
  the level just answered, Your profile › Training days the saved level; no
  level known, no recommendation.
- **Birth year**: plausibility range (age 13-100), not an age gate: an
  implausible year is just not accepted; nothing is blocked.
- **First-use tips**: four inline `TipBanner`s (never modal), dismissible,
  none until the user's settings arrived: effort (inside the effort question
  first time, until dismissed or an effort is picked); set types (top of the
  add-set sheet, until a type is picked there); automatic warm-ups (top of
  the workout in progress once warm-ups were auto-added, until the setting
  is changed); body model (under the Exercises tab's model once loaded,
  until dismissed or a muscle is opened from it). Dismissing or using marks
  it seen for good in `settings.seenTips` (codes `effort`, `setTypes`,
  `autoWarmups`, `muscleModel`; the paywall moments share the list; no local
  flag store, so it follows the user across devices). Tips are only added
  (`arrayUnion`), never written with other settings, so two devices and
  newer versions' codes are kept.
- **Body model hint**: on each of the first three openings of the
  Exercises tab the model lights its muscles once, head to toe, 50 ms each
  (`settings.muscleHintPlays`, `muscleHintLimit`); a tap stops it. It only
  says a muscle can be tapped and is kept apart from the `muscleModel`
  tip, which still shows until dismissed.
- **Explanations for beginners**: each set type has a one-line description
  in the add-set sheet and the bubble's long-press menu. The set bar names
  the kind of set in words (warm-up 1 of 2, drop set 2 of 3; lock screen and
  rest notification follow) and shows a warm-up's or drop set's
  description. A help button by the effort question and row opens one help
  sheet: what effort is and what the app does with it, every step of the
  user's scale, Failed, warm-up sets (with the automatic ramp), drop sets.
- **Update and maintenance gate** (`forge_app_gate`): three rules from
  Remote Config, checked against the installed marketing version (`1.2.0`
  of `1.2.0+7`; build number not compared, a store release always raises
  the version).
  - Keys, all with in-app defaults that ask nothing (absent never blocks):
    `min_version_ios`, `min_version_android`, `recommended_version_ios`,
    `recommended_version_android` (strings, default `''`; missing parts are
    0, a non-version asks nothing), `maintenance` (bool, default `false`,
    both platforms; per platform only via a console condition),
    `maintenance_message` (string, default `''` = the app's own text;
    languages later via a console condition on device language). Created on
    dev and prod (group "App gate", "use in-app default").
  - Order: maintenance (an update does not help), then minimum, then
    recommended.
  - Below minimum: a page whose only action opens the store
    (`https://apps.apple.com/app/id6836913044`,
    `https://play.google.com/store/apps/details?id=com.getworkout.app`).
  - Below recommended (at or above minimum): a sheet offers the update, at
    most once per launch. Update closes it for this launch only; any other
    close dismisses that `recommended_version_*` value for good
    (`app_gate.json` in app support dir); a new value offers it again.
  - `maintenance` true: a page shows `maintenance_message` or the app's
    text, and a retry that fetches Remote Config at once.
  - Timing: startup checks before `runApp` from the last launch's fetch
    (local only, so offline opens as before), then fetches in the
    background, on every resume and on retry, ignoring the 12 h interval; a
    failed fetch keeps the last rules. Only the gate's keys take a fetched
    value mid-session; `paywall_layout` keeps one per session. The app stays
    mounted under a gate page and comes back as it was.
- **Android**: builds with AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.21; CI does
  not build it. Seen on the Android 36 emulator against dev: onboarding end
  to end (3D body models, notification permission, Health Connect's
  permission screen with the privacy policy link, program offer, paywall),
  the exact alarm settings page on workout start, the workout's ongoing
  notification on the `rest` channel with running time in front and
  background, and the workout restored after process kill. Unchecked: a tap
  on that notification (a debug build relaunched without `flutter run`
  cannot load its code), rest mode and its removal on finish, discard and
  sign-out, the Android 16 status bar chip, FCM announcements on a fresh
  install (`workout` channel), camera and backup rules, Google sign-in and
  Play purchases.
