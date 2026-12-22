# App shell, settings and onboarding

## Navigation

- Five tabs (Today, Programs, Exercises, Progress, Profile), each a shell
  branch with its own stack, kept alive and built on first show. Tapping the
  open tab returns to its first page as back would.
- "Add to program" pushes the builder in its exercise's tab. A custom
  exercise's edit form opens in the Exercises tab from anywhere.
- The active workout is full-screen over the tabs and minimizes to a bar above
  them on ⌄, back, or a drag down on the grabber or header.
- A `go` (link, notification tap) replaces its tab's stack (tab = first path
  segment), but a page with unsaved changes (program builder, custom exercise
  form, workout edit, measurement day) is never dropped silently. One router
  guard (`lib/app/routed_unsaved_changes.dart`) brings it up, with the workout
  or paywall over the tabs put away, and asks with the page's own discard
  prompt: keep editing stays, discard redoes the navigation. Pages without
  changes, other tabs' stacks, pushes and tab switches are left alone. Back
  and the guard share one prompt per page, so nothing asks twice.

## Navigation gestures

- Every pushed route needs a `pageBuilder` with `AppPage`
  (`lib/core/pages.dart`): go_router's page for a plain `builder` route has no
  transition and no swipe here. Tab roots and start pages (splash, retry,
  onboarding, suggested program) have no transition on purpose.
- Pages over the flow (paywall, the exercise picker's Add form) are an iOS
  sheet (`SheetPage`) closed by a drag down, from its list's top too, and keep
  a close button; on Android a full-screen dialog.
- A page refusing to pop (unsaved changes) still follows the edge swipe;
  released past the threshold it springs back and its own prompt asks.

## Profile tab

Every change saves at once; a failed save shows a snackbar, from one place
around every page (`SettingsFailureNotice`).

- An Apple relay address (`@privaterelay.appleid.com`) is never shown: a named
  user shows the name alone; with no name and no other address the account
  shows as an Apple account.
- A guest's header opens the guest account sheet (`forge_auth`); its email
  choice opens Sign in in create mode, which links the guest.
- Premium card: the paywall when free, Manage subscription for a subscriber
  (trial, renewing, ending, payment problem); lifetime or granted Premium and
  unknown status get no action.
- Connected apps: the health store, On or Off from step access, re-read on
  resume. On opens the store's settings, Off the Steps page, which explains
  before asking. Hidden without a health store.
- Keep screen on (`settings.keepScreenOn`) holds only while a workout is in
  progress.

## Before the user's document is loaded

`users/{uid}` holds the settings and the profile. Firestore gives a document
never loaded on the device, or last heard is missing, as missing, or as only
the fields written there since, even online until the server answers
(`lib/core/user_document.dart`). For an account the server is then asked, and
without its answer the document is not loaded, never empty. For a guest
missing is empty, so that onboarding opens offline (a guest session that
outlived a reinstall on iOS, whose keychain keeps it, reads as new there).

- The splash stays meanwhile, without a connection for about the 10 s
  Firestore takes to call the app offline. Then the app opens past onboarding, Your profile
  offers Retry, and the read is retried (1 s, doubling to 30 s) until it
  loads. Only then can an account that never finished onboarding be sent
  there. Failures for want of a connection are not reported to Crashlytics.
- Settings show the device defaults meanwhile. A change shows at once, also in
  the workout and the reminders, and is written as its own fields, which
  Firestore keeps through a restart and puts on top of what is stored. What
  builds on a stored value (a list: plates, tracked measurements, own warm-up
  sets, owned equipment; the start of the measurement reminder) would replace
  it unseen, so it is refused with a failed-save snackbar.
- While an account is being deleted the document is neither followed nor
  asked for: Firestore is terminated then (`spec/account-and-privacy.md`).
- The profile's weight follows a weight of today logged meanwhile, not an
  older one: a newer one may be stored.

## Rest sound

`settings.restTimer.alert`. A rest reaching zero in the app plays
`assets/sounds/rest_chime.wav` (generated, no licence), mixed with other audio
and silent in silent mode. The rest notification sounds the same, through one
Android channel per choice (`rest_chime_vibrate`, `rest_chime`,
`rest_vibrate`, `rest_silent`), since Android fixes a channel's sound and
vibration. iOS cannot vibrate without sound, so Vibrate is silent there.

## Start and sign in

- The splash shows its slow-start line after 2 s. A guest session that cannot
  start shows the failed splash with Retry.
- Email errors that belong to a field show under it, the rest as one retryable
  error. "Continue as guest" shows only with nobody signed in, never for the
  app's guest. From Profile or Account, sign in opens full screen over the tab
  bar.

## Units

- Stored metric; kg or lb and cm or in are the user's choice, stored when
  onboarding ends, so that another region on the phone does not change them.
- A lifted weight that matches the user's unit within two decimals was typed
  in it and shows as typed. Otherwise it shows rounded: whole lb (80 kg → 176
  lb), half kg (45 lb → 20.5 kg), or two decimals when rounding would show a
  positive weight as 0.
- Display only: fields store what is typed, converted to kg. An untouched
  field stores nothing, and typing back the shown number keeps its stored kg.
- Estimated 1RM is computed, so always rounded this way. Volume, body weight
  and calculators keep their own formatting.

## Week start

One first day of the week for the whole app: weekly views, charts, strips,
weekday lists, the program week plan (and so the done days workout reminders
know) and the measurement reminder's day. Automatic (default), Monday, Sunday
or Saturday.

- Automatic is the phone's region, not the app's language, followed on change:
  CLDR's weekData `firstDay` (a const table; unlisted is Monday), e.g. `en_US`
  Sunday, `ar_EG` Saturday, `MV` Friday. Without a region it is the language's
  first day in intl's date symbols, else Monday.
- A new week start moves the program week plan once the new week's done days
  arrive, keeping the known ones meanwhile, and not while the list shows a
  failure.
- Only views change: stored dates, program weekdays and schedules, `nextDate`
  and program lengths (counted from the start date) never depend on it.

## Language

Which languages and their rules: `spec/languages.md`.

- Automatic (default) is the phone's first language the app has, else English.
  English is first only through `preferred-supported-locales` in `l10n.yaml`;
  without it gen_l10n sorts locales and the fallback becomes German.
- The setting is per user, so automatic while signed out. It switches at once,
  and everything reading the language follows: content, the generator's
  `lang`, dates, numbers, notification, lock-screen and self-ended-workout
  texts. Reminders are written again, and the announcement topic followed, on
  change.
- Not following it: Android channel names (made at start, phone's language),
  the week start (phone's region), the support details' `locale` (phone's).
- Right to left (ar, he): layout uses directional insets and positions, and
  back and forward arrows mirror. Charts do not: plots, bars and end labels
  run left to right in every language, as their painters and taps are
  physical.

## Onboarding questions

A welcome page, then one question per page, all ten required: goal, obstacle,
level, days per week, equipment, sex, birth year, height, weight, target
weight. No skipping and no closing summary.

- The obstacle ("What stopped you before?") is not stored: it lives in memory
  (`OnboardingObstacle`) and is unknown after a restart; whatever names it
  drops out.
- A ruler or wheel must start somewhere (170 cm, 70 kg, age 30), so a number
  question counts as answered when shown. Target weight follows the weight
  until the user picks one.
- Info pages: Continue on obstacle, level, days and equipment shows a page
  about the answer; Back returns to the question. A step there only promises
  what the app does today: one that stops being true is reworded in the same
  change.
- Sample figures on a stage (welcome, info pages, tour, paywall hero) are
  fixed illustrations per locale (`StageSamples`), in the user's weight unit
  once known, never the user's data.
- The target weight's card estimates the date at the calories calculator's
  pace (`estimateTargetWeight`: 0.5 kg a week down, 0.25 up; 1 lb and 0.5 lb
  for pound users), in whole weeks, marked as an estimate.
- Equipment: a row picks its set (`spec/exercises-and-content.md`); the set's
  sheet ticks single items. Equipment matching no set selects no row and shows
  as custom, with its item count without bodyweight; items that match a set
  again select its row. The generator's equipment question is the same.
- Sex: onboarding and Your profile share one question showing both body
  models. Every body-model screen shows the female one if the user answered
  female, the male one otherwise. Blender sources: `design/models/*.blend`.
- **Days per week recommendation**: the question tags what most lifters at the
  user's level train (beginner 3, intermediate 4, advanced 5). Nothing is
  preselected; with no level known there is no tag.
- **Birth year**: a plausibility range (age 13-100), not an age gate: an
  implausible year is just not accepted.
- The link to an existing account shows on the welcome page for a guest only.
  In Your profile every answer can be changed but not removed.
- Finishing logs the weight answer as the first weigh-in, so Body is not
  empty; nothing if the user already has a weigh-in that day, so a retry never
  adds a second.

## After the questions

1. "Plan being prepared" ticks the answers for about 3 s and moves on once the
   recommendation is known, or known to be absent. It runs once. An answer
   missing after a restart drops its line.
2. The plan page (below).
3. The first choice there (or, with nothing to suggest, right away) goes
   through the three-page tour (`tourFeatures`; its first page answers the
   obstacle), the permission steps and the onboarding paywall. A later choice,
   after a closed days sheet or a failed save, skips the tour and the
   permissions.

**Permission steps**

- Training-day reminders, only while the device does not yet let the app
  notify. Accepting asks the system and, if allowed, turns the workout
  reminder on at its default time; refused or declined moves on silently.
- Steps and cardio, only where a health store exists and steps cannot be read:
  never asked, or refused on Android. Connect asks where the system still can,
  else opens the settings. On iOS an already asked store is skipped, since
  HealthKit would not show its sheet again.
- While a step waits on the system's prompt neither button takes a tap, so a
  slow prompt is never asked twice.

**Plan page**

- The week places the program's days as the training days sheet's default
  would. Minutes and weeks come from the card and show only when it has them;
  sets a week are the read days' sets, each day once (Weekly volume's count).
- Why it fits (`PlanAnswers.fitLines`) names only answers the program matches,
  the level only beside matched days. An exercise opens its page as a preview
  (no favourite, menu or Performance), so nothing leaves onboarding. There is
  no "Not now".
- Start this plan asks the training days after the onboarding paywall, saves a
  copy among the user's programs, starts it and lands on Today; an existing
  copy opens instead. With the days not loaded yet it keeps the copy unstarted
  and opens its page, which starts it.
- On a locked premium program Start this plan opens the paywall. Subscribed,
  it waits until the program unlocks, then saves and goes on. If the server
  has not unlocked it by the end of the detail cubit's retries (about 14 s;
  the webhook can take longer, the fake store never reaches it), or the days
  cannot load, it stops waiting with a snackbar and a tap reads the days
  again. Closed without subscribing, onboarding completes onto Today with
  nothing saved and without the onboarding paywall, since one was just closed.

## First-use tips

Inline banners, never modal, dismissible, none until the user's settings have
arrived. Dismissing or using one marks it seen for good in
`settings.seenTips`; the codes are `Tip` in
`lib/features/settings/domain/user_settings.dart`.

- `effort`: inside the first effort question, until an effort is picked.
- `setTypes`: top of the add-set sheet, until a type is picked there.
- `autoWarmups`: top of the workout once warm-ups were added by themselves,
  until the setting is changed.
- `muscleModel`: under the Exercises tab's model, until a muscle is opened
  from it.
- `modelTurn` (an exercise page's stage), `volumeModel` (Weekly volume's
  model), `trainingDays` (the training days sheet) and `ruler` (under a ruler
  question).
- `onboardingPaywall` is no tip: the paywall moment shares the list.

Seen tips are only added (`arrayUnion`), never written with other settings, so
two devices and a newer version's codes are kept. No local flag store: the
list follows the user across devices.

**Body model hint**: on each of the first three openings of the Exercises tab
(`settings.muscleHintPlays`, `muscleHintLimit`) the model lights its muscles
once; a tap stops it. Kept apart from the `muscleModel` tip, which still shows
until dismissed.

## Explanations for beginners

Each set type has a one-line description in the add-set sheet and the bubble's
long-press menu. The set bar, the lock screen and the rest notification name
the kind of set in words (warm-up 1 of 2, drop set 2 of 3). A help button by
the effort question opens one sheet on effort and set types: when the app does
something new with effort or warm-ups, update it.

## Update and maintenance gate

`forge_app_gate`, three rules from Remote Config, checked against the
installed marketing version (`1.2.0` of `1.2.0+7`; the build number is not
compared, as a store release always raises the version).

- Keys, with in-app defaults that ask nothing, so an absent one never blocks:
  `min_version_ios`, `min_version_android`, `recommended_version_ios`,
  `recommended_version_android` (strings; missing parts are 0, a non-version
  asks nothing), `maintenance` (bool, both platforms; one platform only
  through a console condition), `maintenance_message` (empty is the app's own
  text).
- Order: maintenance (an update does not help), then minimum, then
  recommended.
- Below the minimum: a page whose only action opens the store.
- Below the recommended: a sheet offers the update, at most once per launch.
  Update closes it for this launch only; any other close dismisses that
  `recommended_version_*` value for good (`app_gate.json` in the app support
  folder). A new value offers it again.
- Maintenance: a page with the message and a retry that fetches Remote Config
  at once.
- Startup checks before `runApp` from the last launch's fetch, so opening
  offline works as before; then it fetches in the background, on every resume
  and on retry, ignoring the 12 h interval. A failed fetch keeps the last
  rules. Only the gate's keys take a fetched value mid-session. The app stays
  mounted under a gate page and comes back as it was.

## Android

CI does not build Android.

Unchecked, as the emulator could not show it: a tap on the workout's ongoing
notification (a debug build relaunched without `flutter run` cannot load its
code), its rest mode, its removal on finish, discard and sign-out, the Android
16 status bar chip, FCM announcements on a fresh install (`workout` channel),
camera and backup rules, Google sign-in and Play purchases.
