# GetWorkout

The app's state today: read Now and Open, then only what they point to. How
each feature behaves is in `spec/`, one file per area. No history here: git
has it.

## Now

- **App Store**: 1.0.0 is out in US, GB, CA, AU and NZ. 1.1.0 (build 401, 33
  languages) waits for App Review in one submission with the subscription
  group's version, both subscriptions' versions and the three custom product
  pages; both promoted purchases are in review with it. Manual release (Open ›
  Waits outside).
- **Google Play**: in Google's review for the closed test; not tried on a real
  Android phone.
- **Features**: groups 1-16 are built and on main; content, functions and the
  admin panel are live on dev and prod.
- **Next**:
  1. Once 1.1.0 is approved, release it by hand and open the countries (Open ›
     Waits outside), then Open › An agent can do now › App Store, after the
     release.
  2. Once Google approves the closed test, its link goes to the 12 testers for
     14 days (Open › Waits on the owner).
  3. Meanwhile, the features of the version after 1.1.0 (Open › An agent can
     do now).
- **Waits on the owner**: the growth choices and the checks on a real phone
  (Open › Waits on the owner).
- **Waits outside**: Apple's reviews and trader verification, Google's review
  (Open › Waits outside).

## Product

A workout app for everyone who trains, beginner to advanced. Core loop: pick
or build a program, log today's workout set by set, see progress. Signature:
an interactive 3D body model to browse exercises by muscle and show weekly
training volume.

## Decisions

App-wide decisions only.

- **Identity**: display name GetWorkout, bundle id `com.getworkout.app`
  (permanent), repo `yigit-cuhadar/get_workout`.
- **Environments**: Firebase `getworkout-dev` and `getworkout-prod`, Firestore
  in `eur3`. Debug/profile use dev, release uses prod; no flavors, one bundle
  id.
- **Repository**: public, so no secrets or service account files are ever
  committed. Firebase client config files are not secrets; security rests on
  Firestore and Storage rules.
- **Platforms**: iOS + Android. Admin panel is Flutter web from this repo.
- **Wide screens** (the unfolded iPhone Duo, landscape): Today, Programs and
  Progress lay their cards in two columns (forge `CardColumns`); every other
  page is a centred 600pt column (`PageBody`), clear of the side safe area
  (the owner's pick).
- **Language**: 33 languages (list, address forms and kept English terms:
  `spec/languages.md`); everything beyond en and tr is machine-translated.
  Chinese is Simplified (`zh-Hans`) or Traditional (`zh-Hant`) by the
  phone's script, else its region (TW, HK, MO Traditional). The app follows
  the phone's language; Profile › Appearance › Language overrides it.
- **Countries**: every App Store territory but mainland China, new ones
  automatically, opened when 1.1.0 is released (the owner's call, for reach);
  the EU ones need Apple's trader status. Google Play the same at its
  production release (`spec/languages.md` › Countries).
- **App Store marketing URL**: empty, with no landing page to make (the
  owner's call, 2026-12-17).
- **Subscription levels**: yearly level 1, monthly level 2, so monthly to
  yearly is an upgrade that starts at once (as in GoodNight).
- **In-app events**: none; the owner wants none, so none is proposed.
- **Offer codes**: none for now (the owner); when a channel needs them,
  one-time codes for a free month of the yearly plan, new and lapsed
  subscribers.
- **Monthly with a 12-month commitment**: not now (the owner); look again
  once there is sales data.
- **Store locales**: every locale Apple has, 50 in all. The 11 the app has no
  language for (ten of South Asia, Slovenian) get store text only, say the app
  is in English there and show the English screenshots. Screenshots are made
  in every app language.
- **Accounts**: starts as an anonymous Firebase user. Linking email, Google or
  Apple keeps the uid and data. Signing in to an *existing* account from a
  guest session discards guest data after a warning; no merge. Google sign-in
  uses the platform picker (Android Credential Manager, iOS Google's sheet;
  the admin web build keeps Firebase's popup); closing it returns quietly, no
  error. Sign in with Apple is first on iOS; Android offers Google alone
  (Apple there would need a Services ID).
- **Monetization**: freemium via RevenueCat. Monthly 7.99 USD, yearly 39.99
  USD (regional prices per store), 7-day trial on yearly only.
  - Soft paywall: once at the end of onboarding (after the program
    suggestion), after a free user's 1st, 4th, 7th … workout summary, whenever
    a Premium feature is touched, and from Profile; always closable. Which
    paywall shows comes from RevenueCat offerings, so it changes without an
    app update.
  - Paid traffic: installs attributed to Apple Search Ads campaigns get the
    hard (not dismissible) onboarding paywall, same plans and trial; anyone
    else or anything uncertain gets the soft one. Apple Search Ads only: no
    ATT prompt, no MMP, no Play Install Referrer. The January 2027 test
    (Open › An agent can do now) keeps the soft one, as the app has no
    ratings yet (the owner).
  - A hard paywall locks the app: past onboarding, a user whose current
    offering is hard and who has no Premium (trial counts) gets the
    full-screen hard paywall on every open (cold or from background) until
    trial or subscription, and again if Premium lapses; Restore stays on it;
    it stays open while a purchase awaits approval. Anything unknown
    (entitlement or offering loading, offline, error) lets the user in until
    known or the next open.
  - Premium = program generator, 23 of 29 ready-made programs, calculators,
    the workout's plate breakdown, more than 3 saved programs, Strength and
    Body chart ranges beyond 2 weeks, sets per muscle beyond the three most
    trained and the 12-week volume trend, Body chart series beyond weight and
    body fat, measurement comparison against any day but the previous, the
    Advanced warm-up scheme, smart progression and the recovery map. Free:
    logging, history, calendar, exercises and custom exercises, the 3D model
    and animations, the summary's comparison, records, the Cardio and Steps
    charts, body measurements and photos with the previous day's comparison,
    the Live Activity and timed-set stopwatch, and later the Watch app,
    widgets and exercise videos. Lock looks and the rules of each:
    `spec/premium-scope.md`.
  - A build without a RevenueCat key (`--dart-define=REVENUECAT_IOS_KEY=…`,
    `REVENUECAT_ANDROID_KEY`) uses the fake store in debug/profile and has no
    purchases in release.
- **Settled, not to be raised again** (the owner): the question before the
  rating prompt stays; no trial reminder once auto-renew is cancelled; no CSV
  import; the Premium locks and the onboarding tour stay as they are.
- **Backend**: Blaze plan. Cloud Functions do what a client cannot be trusted
  with or cannot do (list: `spec/data-model.md` › Cloud Functions). The
  program generator is a rule-based server engine in a Cloud Function, no LLM,
  so rules change from the admin panel without an app update; generating needs
  a connection.
- **Offline**: Firestore's persistent cache is the local database. The workout
  in progress is also kept in a local file so a crash never loses sets.
  Derived numbers are computed from workouts on read where the query is small;
  the only stored summary is `exerciseStats`.
- **Privacy**: minimal. In-app account deletion, privacy policy link,
  analytics and crash reports on by default with an opt-out
  (`spec/analytics.md`). No age gate, health notice or data export (EU risk
  accepted). Remote Config (paywall A/B test, update and maintenance gate)
  sends the Firebase installation ID for every user, consent or not.
- **Cloud Functions** (`functions/`): TypeScript, 2nd gen, all in
  `europe-west1` (`src/config.ts`; `functionsRegion` in
  `lib/app/functions_region.dart`, used by app and admin panel, must match).
  Every function but the generator's comes from forge's `forge_functions`,
  configured in `src/config.ts`; the generator's are one file per function;
  all exported from `src/index.ts`. Logic takes its Admin SDK access as a
  parameter so `npm test` (lint, build, `node --test`) runs without an
  emulator. Deploying is the Architect's step, never an agent's (Operations).
- **Dependencies**: kept current (versions in `pubspec.yaml`,
  `functions/package.json`). Held back: TypeScript at 6.0 (typescript-eslint
  lacks 7); `equatable` at 2, only via the `cel` test dependency; the
  `camera_avfoundation` override (`third_party/camera_avfoundation`, patched
  0.11.1; `spec/body-steps-and-calculators.md` › Camera orientation) until
  flutter/flutter#196204 is fixed. Until then do not bump `camera` past what
  0.11.1 satisfies without re-copying the new release and re-applying the
  `PATCH` lines; once fixed upstream, check the iPhone 17 front camera and
  drop the copy and its `dependency_overrides` entry.
- **Notifications**: local for rest end, workout and measurement reminders;
  FCM topic push for announcements.
- **Announcement links**: a pushed announcement may open any app route, so the
  panel can point anywhere without a release; only a same-app path is taken;
  anything else, or a route this version lacks, opens Today.
- **Google Play Console**: personal developer account, so a closed test with
  12+ testers for 14 days precedes production. Declarations and set-up:
  `spec/google-play.md`.
- **Exercise animations**: every exercise is a skeletal animation on the app's
  own body model, not video; Claude writes them all. How recipes are written
  and checked: `workflow/animations.md`. One recipe file per exercise,
  `content/animations/<id>.json`, carrying its status. A batch passing the
  checks is approved and released without waiting for the owner, who reports
  mistakes later. The recipe (poses, timing, gear) is stored in Firestore next
  to the catalogue and solved on the phone; body models and the solver ship in
  the app. Batches follow equipment families; an exercise gets its correct
  form and its mistakes in the same batch. Gear is designed once: one kit per
  piece of equipment, approved once, named by every exercise using it; no
  exercise draws its own.

## Features

Groups 1-16 are built: foundation, body model, exercises, programs, workout,
progress, ready-made programs and generator, body and cardio, launch
readiness, UX pass, design in code, analytics, admin panel, generator rebuild,
exercise animations, Premium scope.

Later (owner's list):
- Health improvements beyond writing workouts.
- Apple Watch improvements.
- Streaks, achievements and the like.
- Quick routines and templates outside programs.
- Exercise images and videos (beyond the animations).
- Rest set per series.

## Open

Everything still open, each item once; an item goes when done.

### An agent can do now

- **The version after 1.1.0**, in this order; looks: "Product ideas" in
  `design/decisions.md`.
  1. The workout page in rows is built. Left: the device checks of
     `spec/checks.md`, before the release, and new pictures of it with the
     release: the store shot `logger` (its caption: Waits on the owner),
     `docs/readme/04_logger.webp` and `demo_logger.webp`.
  2. The share card of a finished workout (GP6).
  3. The free program offered after the onboarding paywall (GP1).
  4. Today's Recovery card below the shortcuts (GP4).
  5. Values in the Strength list (GP5).
  6. The "Free" filter (GP10).
  7. Writing workouts to Apple Health / Health Connect (GP7).
  8. The weekly goal with its notification (GP9, GP9b).
  9. The home screen widget (GP8).

  Before any build that contains #437: re-pin to the forge release with
  MobileAppForge #268 (`forge_account`: the sync status stops listening during
  a deletion, or iOS can crash in `terminate()`; a failed retry keeps the
  writes held). With it: drop announcement taps while a deletion is under way
  (`lib/app/tapped_pages.dart`) and adapt `test/app/flow_harness.dart` and
  `test/app/router_test.dart`.

  Also in it: the paywall layout fixed at `b`, only the benefits test staying
  (the code still reads `paywall_layout`); the trial reminder cancelled once
  auto-renew is off (it still comes today).
- **A superset finished again** with one effort question still open is not
  held in view (`keep_in_view.dart`, `didUpdateWidget`).
- **Unused texts**: 54 strings of `lib/l10n/app_en.arb` that no code reads;
  remove them from every language in one PR, with a CI check against new ones.
- **`ForgeChip` at large text**: its height is fixed, so its text is cut in
  the calendar, the program pages, the area picker and the exercise library;
  it has to grow in `forge_ui`.
- **Small iPhone** (iPhone SE): the body figure on the plan-building screen
  overlaps its title and list.
- **Onboarding redesign** (2026-12-11): the owner's picks of
  `design/canvas/onboarding-redesign.html` (its row in `design/decisions.md`)
  are built on Forge v0.114.0 and checked on the iOS simulator; left: an
  Android check on the emulator.
- **Forge v0.112.0 and v0.113.0 on devices and in the panels** (2026-12-11):
  their functions and admin panel are deployed to dev and prod. Left, the
  device checks: announcements followed on the resume after the APNs token
  arrived (allow, then background and back); the Live Activity: a rest button
  pressed after the rest's stale date changes nothing, swiped away then back
  to the app it returns, a press with the app killed applies when the app is
  opened within 4 h (`workoutIdleLimit`) and is dropped after, and (Forge
  v0.140.0) updating from 1.1.0 during a workout leaves one activity once the
  app is opened; until then its buttons change nothing on the lock screen;
  Manage subscription opens RevenueCat's Customer Center for a subscriber (on
  since 2026-12-14), its cancel path offering the free month, and the store's
  page where it cannot show. In the panels: Sync from RevenueCat and the
  refunds and billing issues card.
- **Large text beyond Today and Progress** is still unchecked screen by
  screen; the muscle rows that overlapped are fixed (Forge v0.84.0's BandBar).
  Each accessibility feature checked across the common tasks (Larger Text,
  VoiceOver, Reduced Motion, contrast) can then be added to App Store
  Connect's accessibility labels, which declare only Dark Interface
  (`spec/subscription-and-paywall.md` › App Store listing).
- **Screens with fuller data** (`tool/seed_demo.dart` fills a dev account):
  Body with several weigh-ins, measurement days and photos; the past-workout
  band's four figures; the Cardio distance tile ("18.4 km" may wrap).
- **Animations, rig**: compare with Tripo's rig, only if Blender's weights
  prove too weak.
- **App Check**, per project: add each debug build's token on dev. The owner's
  call (2026-12-15): look at enforcing once 1.1.0 has been out a few days,
  Storage and the app's callables first, by the console's verified share per
  product (Cloud Monitoring's `firebaseappcheck.googleapis.com` metrics show
  only Authentication: on prod 35 requests to 2026-12-15, all valid); then add
  `enforceAppCheck: true` to the app's callables
  (`spec/account-and-privacy.md` › App Check). Not on Firestore until most
  users have the first version with #435 (1.1.0 is without it): before it, a
  workout the server refuses can be lost. Until then the rules of `workouts`,
  `exerciseStats` and `users/{uid}` change only with great care.

- **BigQuery on dev**: once its first export lands, set the Analytics
  dataset's default table expiration to 425 days, as on prod.
- **Events on Android** (`spec/analytics.md`): seen only on the iOS simulator.

- **App Store, after the release** of 1.1.0 and the countries (Waits
  outside), in order; the commands: `workflow/store-screenshots.md` › Upload.
  1. The three existing pages' keywords in every locale (step 4; its command
     names the three on purpose). Apple takes only a live version's terms;
     until then they hold en-US picks from 1.0.0's. It is the first write
     `tools/asc_pages.py` makes: dry run first; whether Apple takes a keyword
     change on an approved page without a new page version is unproven.
  2. On the owner's word, create "Home & dumbbell plan", "Muscle recovery
     map" and "Body & progress" of `store/custom_product_pages.json`, upload
     their screenshots and submit them for review (step 5). The first keeps
     its screenshot order although its first shot shows a "Full gym" plan
     (the owner's call).
  3. On a non-English storefront, see whether the product page header and
     search image show: they are set on en-US alone (no other locale, no
     custom page), and the fallback `workflow/store-screenshots.md` › Upload
     counts on is unproven. If not, add them to every locale with the next
     version.
- **With the next app version**: the keyword fields of 13
  `store/app_store_*.txt` files (their notes say so) differ from 1.1.0's,
  locked in review, and go in with `tools/asc_listing.py`; once it is live
  those locales' page keywords are picked again from them. TestFlight's What
  to Test goes with each build. Not made: an app preview video, a privacy
  choices page.
- **Store analytics, first read**: once the report request has instances (a
  day or two after it), run Operations › Store analytics' `funnel` once. Its
  column names come from Apple's documentation, not a real file: where it
  stops naming a header, fix the tool. No baseline: App Analytics and Trends
  show nothing for the last 90 days, and the app has no ratings.
- **Apple Ads test**: two Canada campaigns, 2-15 January 2027, exact match,
  49 USD at most: plan terms on the page Strength program, log terms on Gym
  log (ids, bids and how to stop them: the forge's `LOCAL.md`). Read taps,
  installs and spend from Apple's API, trials from RevenueCat's
  `ad_campaign_id`, per campaign: some 20 taps each show only a large
  difference. One that has spent 12 USD without an install: propose to the
  owner to pause it. Raising a bid is the owner's call.

### Waits on the owner

- **Effort in Recovery**, an open question: does an exercise's one effort
  answer count for its unrated sets too
  (`lib/features/recovery/domain/recovery.dart`, `effortOf`)? Today it counts
  for its last working set only.
- **Caption of the store shot `logger`**: it promises plates, which the
  workout page now keeps in a set's options; asked when the shot is remade.
- **Growth choices, put to the owner and unanswered**; January is the
  category's peak, so earlier is worth more: one January in-app event
  (reverses Decisions › In-app events); a web exercise library with
  universal links (reverses Decisions › App Store marketing URL); lower
  prices in low-income storefronts while there are no subscribers; after the
  Apple Ads test, a bigger one of 300-500 USD with the hard paywall (needs
  RevenueCat's set-up, below); faceless short videos from the mistake animations (the owner opens
  the accounts and posts).
- **Age rating**: App Store Connect shows a banner "Review New Questions on
  Age Ratings" (location sharing, dating). The API shows every answer given;
  the owner opens App Information › Age Ratings once to confirm.
- **Win-back offers**: their "App Store Status" column on the website is
  blank; look once 1.1.0 is live.
- **Vendor number** (App Store Connect › Payments and Financial Reports) into
  the forge's `LOCAL.md`, for sales reports through the API (low).

- **RevenueCat's Apple Search Ads set-up** for the hard paywall: the steps are
  in `spec/subscription-and-paywall.md` › Hard paywall for paid traffic.
- **Email change**: confirming one and landing on the new address, not checked
  on a device (`spec/account-and-privacy.md`).
- **1.1.0 on the phone** (the internal TestFlight build): Sign in with Apple
  and a purchase, which the simulator could not show.
- **Slate+ on the phone** (2026-12-04): built, and seen on the simulator with
  demo data: Today, the workout header, Progress in light and dark, Strength,
  Body, the exercise page's Performance. Not looked at: the workout summary's
  figures, large text, Weekly volume's 12-week trend and a chart range beyond
  2 weeks.

- **Paywall benefits test in the console** (2026-12-11), the only paywall
  test: create the
  `paywall_benefits` Remote Config parameter (`rows`, default) and its A/B
  Testing experiment (arms `rows` and `table`, goal `paywall_purchase`) on dev
  and prod once the redesign is released (`paywall_layout`'s console default
  is `b` on both since 2026-12-12). The admin panel can set the parameter
  after its next deploy (no tool in `tools/` does); experiments are
  console-only.

- **Universal Links / App Links** (2026-11-29, later): web links such as a
  shared program opening the app there. Needs a domain (Firebase Hosting can
  serve it), `apple-app-site-association`, `assetlinks.json`, Associated
  Domains on iOS, an intent filter on Android; reuses the push deep links'
  allowed routes. The owner says when.
- **Review marks on the owner's prod account** (2026-11-27): it has the admin
  claim (shows animations under review), and the 271 animated exercises are
  its favourites to tell them apart. The owner says when the favourites, or
  the claim, should go.
- **Playback details, to be drawn and asked** (an agent draws the rows first):
  whether pause and half speed survive a chip change (currently yes) and
  whether a speed change restarts the loop (currently yes).
  `spec/exercise-animations.md` › In the app.
- **Animations on the owner's phone**: speed and feel (60 fps).
- **Draft animations in the rules**: `firestore.rules` lets any signed-in user
  read draft documents (the app shows them to admins only); narrowing to the
  admin claim is a rules deploy the owner has not asked for.
- **Generator rules**, for the owner to tune in the panel: known gaps under
  `spec/programs.md` › Program generator.
- **Generator offline** is not tried on a device (the simulator cannot go
  offline on its own).
- **Health on a real device**: health cardio sessions; users who allowed steps
  before #118 are asked for workouts only through Allow access again; the real
  Apple Health / Health Connect prompts.
- **Google sign-in**: a completed native sign-in, guest link and re-sign-in on
  both platforms.
- **Body photos, not confirmed on a device**: camera permission denial text,
  the ghost's alignment (front previews mirrored, saved photos not), retake,
  restore from the bucket, iOS backup exclusion; the patched
  `third_party/camera_avfoundation` (Decisions › Dependencies) on an iPhone
  17. A measurement day's four photos did upload from the owner's iPhone
      (2026-11-18).
- **Subscription trial** not checked: the owner's Apple ID already subscribed
  in the group, and the dev sandbox tester's sign-in looped after the
  verification code (2026-11-24). Its wording has not been seen on a device
  either: "7-day" or "1-week", by the unit StoreKit reports.
- **Workout on the lock screen (iOS)**: on a phone (2026-11-30) the rest
  stayed at 0:00 and its notification did not come; both were changed the same
  day and wait for a phone check, as does the rest card's new layout
  (2026-12-01, under 160 pt; it was cut at top and bottom). Not checked: a tap
  with the workout page under the picker or paywall, below iOS 17.
- **Notifications, not verified**: a tap on a push on iOS;
  `Notifications.openSettings` (reminder tiles' "open settings") on either
  platform; where the iOS steps hint's "Open Settings" (`app-settings:`) lands
  on a device.
- **Legal pages** are not reviewed by a lawyer.
- **Native check of the new languages** (optional): a native speaker's pass
  over the ARB file, store text and a sample of exercises for every language
  but en and tr.
- **Google Play** (Decisions › Google Play Console): the 12 testers of the
  email list "GetWorkout testers" (13 with the owner; all are license testers,
  so their purchases are test purchases) join the closed test from its opt-in
  link once Google approves it; after 14 days the owner applies for production
  access. A purchase, a renewal and a restore are tried on an Android phone
  with a license tester, as on iOS.

### Waits outside

- **Featuring nomination** "GetWorkout 1.1: a fitting program, in 33
  languages", sent to Apple with 7 January 2027 as its date. If 1.1.0 comes
  out later, move the date through the API (the PATCH needs `"submitted":
  true` beside it).
- **App Review of 1.1.0** (build 401), in one submission with the version of
  the subscription group "GetWorkout Premium", the versions of "Premium
  Monthly" and "Premium Yearly" (their new localizations and images) and the
  three custom product pages; both promoted purchases are in review with it,
  and the new product page header and search image (`store/creative/`) go
  live with it. Apple's holiday notice says reviews may take longer. If App
  Review comes back, answer it: the review notes open
  with a section on guideline 3.1.2(c), under which an earlier build was
  rejected (the trial outshining the billed amount; fixed on the paywall).
  Once approved, the owner releases it by hand (manual release, no phased
  release), well before the featuring date of 7 January 2027, for everyone at
  once; then turn on every territory but mainland China and "available in
  new territories" (Decisions › Countries), and read the availability back:
  on GoodNight the website's confirm switched China on although its box was
  empty.
  Then: the win-back offers promoted on the product page
  (`promotionIntent` `USE_AUTO_GENERATED_ASSETS`, the owner's call).
- **Plate pinch carry's new walk**: approved and on dev; import it to prod
  once 1.1.0's new build (Forge v0.122.0) is released.
- **Apple's verification of the trader status** (EU DSA), sent by the owner
  2026-12-01, before the EU countries of Decisions › Countries (Ireland is
  switched on already but "cannot sell" until then): App Store
  Connect › Business › Complete Compliance Requirements, as a trader with the
  Apple account's address, the owner's phone and getworkout.support@gmail.com.
  An agent fills the form; the owner enters the email and SMS codes and
  uploads the identification documents of its last step, without which nothing
  is saved.
- **Google's review of the Play closed test** (sent 2026-12-01): the alpha
  rollout of 326 and the first App content declarations, store listing and
  store settings. Record the result here and in Now.
  After it, upload the nine corrected feature graphics
  (`store/screenshots/<lang>/feature_graphic.png`): the live ones show the
  bench press as a mistake.
- **Android, unchecked**: what the emulator could not show
  (`spec/app-shell-settings-and-onboarding.md` › Android) waits for a real
  Android phone, at the latest the closed test's.
- **Android, first topic subscription**: on a fresh emulator install it failed
  twice with "FCM Registration failed" and succeeded at the next resume. If
  real devices show it too, retry shortly after the failure.

## Operations

Paths are from the app root; `tools/` is the forge's, run from the forge root.

- **Run**: `flutter run` (environments: Decisions). Admin panel: `flutter run
  -d chrome -t lib/main_admin.dart` against dev, with an admin-claim account
  (`tool/set_admin.sh`).
- **Checks before a commit**: `dart format lib tool test && flutter analyze &&
  flutter test`; in `functions/`, `npm test`. CI repeats both.
- **Deploy**: functions `firebase deploy --only functions --project <id>`
  (Architect only; their secrets set on the project first); legal pages
  `firebase deploy --only hosting:legal --project getworkout-prod`; admin
  panel `tool/deploy_admin.sh <dev|prod>`; content `dart run
  tool/import_content.dart --project <id>` (validates, writes only what
  changed). Rules and indexes are wired in `firebase.json`.
- **TestFlight**: from the forge root, on `main`, `tools/ios_upload.sh <app
  dir> ios/Firebase/prod/GoogleService-Info.plist
  --dart-define=REVENUECAT_IOS_KEY=...`.
- **Google Play**: from the forge root, on `main`, `tools/android_upload.sh
  <app dir> <internal|alpha|production>
  --dart-define=REVENUECAT_ANDROID_KEY=...` (`none` only builds the bundle).
- **Secrets**, by name. macOS Keychain via `tools/secret.sh`:
  `ASC_API_KEY_P8`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_IAP_KEY_P8`,
  `REVENUECAT_IOS_KEY`, `REVENUECAT_ANDROID_KEY`, `REVENUECAT_SECRET_KEY`,
  `RC_WEBHOOK_AUTH_dev`, `RC_WEBHOOK_AUTH_prod`, `PLAY_SERVICE_ACCOUNT_JSON`,
  `ANDROID_UPLOAD_KEYSTORE_get_workout`,
  `ANDROID_UPLOAD_KEYSTORE_PASSWORD_get_workout`, and a copy of
  `SUPPORT_GMAIL_APP_PASSWORD`. Firebase Functions secrets, per project:
  `REVENUECAT_WEBHOOK_AUTHORIZATION`, `APPLE_SIGN_IN_KEY`,
  `SUPPORT_GMAIL_APP_PASSWORD`, `REVENUECAT_API_KEY` (`spec/data-model.md` ›
  Cloud Functions).
- **Store analytics**: the app has an ongoing analytics report request in App
  Store Connect; `tools/asc_analytics.py funnel <app id>` reads where its
  downloads come from, by campaign too. A link to the app posted on a
  channel is that channel's campaign link of `store/campaign_links.json`.
- **Google access token**: `tool/` scripts that reach a Firebase project read
  `GOOGLE_ACCESS_TOKEN`; how to get one, account ids and the owner's device
  are in the forge's `workflow/release.md` and its local notes file.
- **Local prerequisites**: Flutter 3.50.1 (`.github/workflows/ci.yml`); for
  the animation tools Blender 5.2 at `/Applications` and python3 with numpy
  and Pillow.

## Design

The code is the source. New looks are drawn in `design/canvas/` (the forge's
`workflow/design.md`); `design/studio.html` is an archive; every batch's
picks are in `design/decisions.md`.

Rules the code does not show:
- Colours muted; black is not a default accent; plates' competition colours
  are the one exception.
- Forge owns theme engine, type scale, controls, cards, feedback states; the
  app keeps its product's own (set bubbles and rows, exercise cards, what
  calendar marks mean).
- An edit form has Save in the top bar; an action ending or starting a flow is
  a full-width button in the Scaffold's bottom bar (so a snackbar sits above
  it).
- Choice pickers are bottom sheets, a time the system picker; confirmations
  are dialogs, Cancel the secondary button.
- A locked control stays full colour with a lock and opens the paywall.
- Every menu row has an icon.
- Loading shows inside each loading component, never a page spinner.
- A state no drawing shows uses the standard forms (EmptyView, SectionCard's
  loading and error, the button's loading, a snackbar).
- A setting's default option is labelled "(default)".
- Dates carry the year only when not this year.
- Opening focuses the field in the workout, exercise and cardio note sheets,
  the Bar weight dialog, the plate dialog's weight and the builder's Rename
  dialog; Save as program, the new custom exercise page and the set sheet's
  note open unfocused.
