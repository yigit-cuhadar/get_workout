# Analytics

Firebase Analytics with the BigQuery export, reported in the admin panel's
Dashboard; no second analytics tool.

## Collection

On for every user until "Share usage data" is turned off; how the answer is
read and followed: `spec/account-and-privacy.md` › Analytics consent.

- Analytics and Crashlytics collect in prod release builds and, for DebugView,
  in debug and profile builds into dev.
- Never the advertising ID, Android ID or IDFV, and no ad personalisation
  signals (the manifest removes the `AD_ID` permission).
- Until the stored answer is known, Forge's telemetry holds events and screens
  (at most 100): sent in order once collection starts, dropped on a no or a
  change of user. User id and properties are set once it starts.
- The Firebase uid is the Analytics user id and RevenueCat's app user id, so
  events join with Firestore and RevenueCat in BigQuery. It is cleared on
  sign-out and reset on account deletion.

## Screen views

`screen_view` fires whenever another page, sheet or dialog route comes in
front, tab switches included (forge_analytics' `ScreenViews`). The name is the
route's, set in `lib/app/router.dart`, not the widget class. A dialog or sheet
without a route logs none. The SDKs' own screen reporting is off in
`Info.plist` and `AndroidManifest.xml`.

## Events and user properties

The catalogue is `lib/features/analytics/domain/analytics.dart`. Rules it does
not say:

- snake_case names. Parameter values are codes and content ids, never free
  text. Flags are the strings `"true"` and `"false"`: Analytics takes no
  booleans.
- `paywall_view` (the paywall A/B tests' activation event) and
  `paywall_purchase` (their goal) keep their names and their `layout` and
  `benefits` parameters. `moment` is `user` for a paywall the user opened;
  `feature` is then what opened it (`PaywallOpener`: a lock's
  `PremiumFeature`, `account_row` or `premium_card`; any other code in the
  route is dropped), left out when the app opened it (a moment, an
  announcement's link).
- `paywall_purchase` also counts a pending purchase approved while the
  paywall is open; `trial` is whether the plan bought carried a free trial.
  `paywall_purchase_fail` is a purchase that ended without Premium, `reason`
  forge_purchases' `PurchaseMiss` code (a cancelled sheet included). A
  pending purchase logs one with `reason` `pending` and may still log
  `paywall_purchase` once approved, with its trial reminder; a funnel counts
  `pending` apart from the failures.
- `paywall_close` only follows a `paywall_view`, so a paywall whose plans
  never showed counts no close. `paywall_load_fail` (`moment`, `feature`) is
  once per paywall, however often Retry fails, and never for a user with
  Premium. `premium_lock_tap` fires on every lock tap, a
  paywall already open or not.
- `notification_tap`, not `notification_open`: Analytics reserves that for FCM
  and refuses it. `app_exception` is Crashlytics' own.
- `premium_lock_tap` has one `PremiumFeature` per lock of
  `spec/premium-scope.md`.
- Only new entries are logged: `weight_log`, `measurement_day_save` and
  `cardio_log` not on edits; `program_create` and `program_edit` only on the
  builder's save (Save as program after a workout logs none).
- `workout_start` is `free` or `program` at the start, `past` when a past
  workout is saved. `workout_complete` is for live workouts only. Leaving an
  empty workout is no `workout_discard`.
- `workout_count` is the server's count before this workout plus one, left out
  when the server does not answer; `first_workout_complete` then follows the
  summary's own "first ever". `personal_record` is one per record kind beaten.
  `self_ended` is a workout that ended by itself after idling.
- A workout the server refused comes back in progress; finishing it again
  logs nothing (no `workout_complete`, first workout or records): its id is
  kept as `refused` with the device's workouts, across launches, until that
  workout is no longer the one on screen.
- `onboarding_step` fires each time a question step shows, Back included; the
  program, tour and permissions steps once per page. Info pages and "plan
  being prepared" are not steps. `onboarding_complete` fires when the
  suggestion is left, `exit` saying how: `started`, `saved` (copied, its days
  not loaded yet, so its page starts it), `existing_copy`, `others`,
  `no_suggestion`, `declined` (a premium suggestion whose paywall showed and
  was closed; with a page already above the suggestion no paywall opens and
  it stays, logging nothing).
- `permission_result` is each answer to the app asking for notifications
  (onboarding, the rest notification before the first workout, the reminder
  settings) or the health store (onboarding, Steps): `not_now` for the app's
  own "Not now", else the device's answer; `unknown` where iOS does not tell
  (health) or the request failed. A refusal the device gave earlier without asking again counts as
  `refused`; the forge's explanation dialog in Settings logs no `not_now`.
- `sign_up` is a guest linking (before email verification), `login` signing in
  to an existing account. An account with several methods names one: Apple,
  then Google, then email.
- `sign_out` is logged before signing out, so it is still the user's;
  `account_delete` once the server deleted the data, before collection stops.
  Deletion resets Analytics, so the next guest is a new `first_open`.
- `program_start` is `onboarding` when onboarding's plan starts the program,
  from the suggestion or from the program page it opens. `program_generate`
  counts every generation, Regenerate included.
- `exercise_search` is a search typed into an empty field, library or picker.
  `rest_skip` also counts on the lock screen. `steps_connect`'s `granted` is
  whether steps can be read (iOS never tells a refusal).

Open: events were seen only on the iOS simulator against dev, not yet on
Android.

## Custom definitions

`analytics/definitions.json` holds the custom dimensions and metrics;
`analytics_definitions_test.dart` checks each is a parameter or property the
app sends. They are registered on each property with the forge's
`tools/ga_definitions.py`. Registered are the parameters worth a report of
their own; the others stay in BigQuery only: ids with too many values
(`exercise_id`), positions and counts read as raw numbers (`index`,
`workout_count`, `photos`, `days`), flags and codes another dimension
already covers (`premium`, `granted`, `offering`), and `goal` of
`program_generate`. That `goal` is also the name of a user property, which is
registered: in BigQuery, read the event's from `event_params` and the user's
from `user_properties`.

The privacy policy names the analytics in groups with examples and what is
never sent: an event in an existing group needs no change to it.

## Crash symbols

The Runner's `flutterfire upload-crashlytics-symbols` phase reads
`firebase.json` (Debug and Profile to the dev app, Release to prod). Debug
builds make no dSYM, so the dev console lists them as missing; only simulator
crash reports are affected.

## BigQuery

- Linked on prod and dev, all three apps, no advertising identifiers, into
  `analytics_<property>` in the `europe` multi-region. Daily export only, no
  streaming, so the Dashboard shows up to yesterday. Crashlytics exports too,
  for the crash-free rates.
- The privacy policy's 14 months is Google Analytics' event and user data
  retention on both properties (prod 565341735, dev 565325900, account
  146870395), the 425-day default table expiration of prod's
  `analytics_565341735`, and the default partition expiration of
  `firebase_crashlytics` and `firebase_sessions` on both projects.
- Open: set the same default table expiration on dev's `analytics_565325900`
  once its first export has landed.

## Dashboard functions

`forge_functions`, with the app's workout metrics in
`functions/src/dashboard/metrics.ts`. BigQuery and RevenueCat are read only
through admin-only functions, never from the browser. Each project's panel
shows its own data.

- `dashboardNightly` (09:00 Europe/Istanbul) and `dashboardRefresh` store
  reports in `dashboard/`: 7, 30 and 90-day periods ending at the latest
  `events_` day, retention (8 complete weekly install cohorts, day 1, 7 and
  30), revenue, and a status: `ok`, `no-data` before the first export, or
  `error` naming the failed parts, with the others still written.
- `dashboardRange` answers a custom range of at most 366 days live.
- Revenue is RevenueCat's API v2 overview, prod only: RevenueCat has one
  project, so the dev panel shows none. A daily copy goes to
  `dashboardRevenue/{day}`; a past day's MRR is the latest snapshot of the
  week up to it, read ascending (a descending id query needs an index).
  Deploying needs the `REVENUECAT_API_KEY` secret on both projects.
- `revenueCatWebhook` stores every event in `revenueEvents/{event id}`. Trials
  and paid purchases count production events on prod, plus sandbox ones on
  dev, and join Analytics through the user id. Account deletion clears the uid
  from its events (sums kept), before and again after the sign-in goes.
- `dashboardBilling` lists the latest events with a `billingProblem`, for the
  refunds and billing issues card; events stored before Forge v0.112.0 have
  none.
- Users in crash-free and top issues are Crashlytics installations against
  Analytics' active app instances.

## Dashboard page

`/dashboard`, the panel's landing page: tiles over Growth, Funnel, Retention,
Revenue, Usage and Quality for 7, 30 or 90 days or a custom range, each with
its change against the previous period.

- Opening it, and Refresh now (client timeout 540 s), reads every `dashboard`
  document. A custom range lies in the 14 months up to the last day (timeout
  300 s; more than 366 days is refused before asking). Before the first
  export: no data yet, the revenue snapshot only.
- Changes: counts in whole percent, none when the previous period is unknown
  or zero; shares in points to one decimal.
- The paywall test card counts the `paywall_layout` test's arms within the
  period: `paywall_view` by `layout`, `paywall_purchase` by `layout` and
  `plan` (`dashboardConfig.paywallTest` in `functions/src/config.ts`).
  Opted-out users are missing; the verdict stays in Firebase A/B Testing. A
  plan missing from the config counts in Purchases but has no column: add it
  there when the offering gains one.
