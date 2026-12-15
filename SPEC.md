# GetWorkout

Single source of truth for this app. To resume, read Now and Open, then only
the sections they point to.

## Now

Updated 2026-12-15. Keep this block and Open true with every change.

- **State**: groups 1-14 and Group 15's animation code are on main. iOS
  1.0.0 (build 326: Forge v0.80.0, all of Group 16 and the owner's
  2026-12-01 findings) and both subscriptions passed App Review; the owner
  had it released by hand 2026-12-12, in US, GB, CA, AU and NZ (Ireland
  sells nothing until Apple verifies the trader status). Version 1.1.0
  (build 356: Forge v0.118.0, 24 languages) went to App Review
  2026-12-12 with the subscriptions' descriptions in every language, its
  store content entered; the same content is on Google Play, where 356 is
  on Closed testing (alpha). All 419 live exercises have an approved animation, on dev and
  prod (2026-11-30). Google Play
  (2026-12-01): version code 326 is on Internal testing, and its Closed
  testing (alpha) rollout went to Google's review 2026-12-01 together with
  every App content declaration, the store listing and the store settings;
  Play billing is set up; nothing of it is tried on an Android device yet. `functions/` uses forge_functions' release asset. Forge
  v0.68.0's functions and admin panel are deployed to dev and prod
  (2026-11-30); the dev Paywall test card is filled. Second gym test fixes
  (2026-11-30, Forge v0.70.0: picker's Add above the keyboard, keyboard
  dismissal, rest notification scheduled at rest start, set-first rest card,
  weekly sets by training days, supersets as one block, no workout volume in
  kg) are checked on the simulator, not on the phone. Group 16 is on main
  in full (Forge v0.80.0), checked on the simulator 2026-12-01 and tried by
  the owner on TestFlight (build 326). A code audit's fixes are on main
  after build 326, so they are in neither store build (2026-12-02): the
  calendar's failed month no longer turns itself back into a stale ready
  one, a chart range of whole weeks ends on its last week's last day, a bar
  weight of NaN falls back to the standard bar, a user change clears the
  previous user's premium, the workout editor's reps and seconds boxes are
  no longer filled with a grouped thousand it cannot read back, a deload
  stops at one step instead of reaching no weight, Stop in a one-sided
  set's switch no longer throws the measured side away, the program builder
  waits instead of drawing an unknown exercise as gone (its Save was dead
  there), and the admin editors ask before unsaved changes are lost. A UX
  batch from the owner's 2026-12-02 walkthrough followed (Forge v0.84.0,
  which also carries the audit's forge fix, the all-zero bar series):
  sixteen picks of `design/canvas/ux-findings.html`, checked on the
  simulator and in no build yet. Eleven animation recipes are fixed
  (2026-12-03, the owner approved all eleven): the hip thrust's back stays
  on the bench and the step-up's foot no longer goes through the box. The
  nine that folded a leg between keys it is straight at are fixed in the
  solver instead (Forge v0.85.0 holds a leg's stretch between keys the way
  it holds an arm's), so their mid poses are gone again and every other
  recipe that folded is straight too. It is imported to dev and prod; the
  thumbnails ride the next build. The studio is
  drawn up to the code again (2026-12-03: Group 16, the owner's findings,
  both test batches and the UX batch; a Recovery page and card are new),
  and Slate+ (the eight picks of
  `design/canvas/slate-plus.html`) is built on Forge v0.87.0 (2026-12-04),
  in no store build; checked on the simulator with demo data except the
  summary and large text (Open › Waits on the owner). The onboarding
  rework (the picks of `design/canvas/onboarding-rework.html`: obstacle
  question, info pages, target-weight estimate, "plan being prepared", plan
  page, tour, trial timeline and reminder) is built on Forge v0.111.0
  (2026-12-11), checked on the iOS simulator from welcome to Today the
  same day; in no store build. Forge v0.112.0 followed the same day
  (announcements retried while iOS has no APNs token, Live Activity
  presses judged by their time and the activity re-shown on every return,
  Manage subscription on the store's page, `functions/` on
  forge_functions v0.112.0 with the RevenueCat-synced webhook), then
  v0.113.0 (`0999d07`: admin Premium for users RevenueCat has not seen,
  Last change shown empty when there is none, the Users table when
  narrow); both deployed to dev and prod (functions and admin panel,
  2026-12-11), not checked on a device yet (Open › An agent can do now).
  The onboarding redesign (`design/canvas/onboarding-redesign.html`:
  staged welcome, info pages and tour, "plan being prepared", plan page,
  paywall hero, benefits A/B test, trial timeline) is built on Forge
  v0.114.0 and checked on the iOS simulator; it rides the next build, and
  its A/B test waits on the console (Open › Paywall benefits test in the
  console). The paywall fold (`design/canvas/paywall-fold.html`: plans,
  price and button on the first screen; cards the default layout) is on
  Forge v0.115.0 and checked on the iOS simulator in every layout.
  Store content for the next version (2026-12-12): the screenshot and
  name picks of `design/canvas/store-screenshots-next.html` and the
  texts in nine languages in `store/`; the screenshots of all nine and
  Google Play's feature graphics are in `store/screenshots/`
  (`workflow/store-screenshots.md`), to enter with the next version
  (Open › An agent can do now).
  Fifteen more languages (Decisions › Language) are built on Forge
  v0.117.0 (right-to-left forge_ui since v0.116.0); their content, their
  generator texts (rules version 7 on dev, 6 on prod) and the functions
  with their announcement topics are on dev and prod (2026-12-12). ar and
  he are checked on the iOS simulator (2026-12-12): a figure such as
  `62.5 kg × 8`, a range, a sign or a Latin name next to a number keeps its
  order through Unicode isolates in their ARB files, Arabic dates use
  Western digits, and the charts' date labels stay under their ends
  (Forge v0.118.0).
  App Store Connect (2026-12-14): billing grace period, win-back offers,
  accessibility labels, a featuring nomination, iPhone-only availability
  and the cancel-sheet retention message are set (Feature notes ›
  Subscription and paywall); Customer Center is on in the app, in no build
  yet and not tried on a device. The product page's header and search
  results images and both subscriptions' promotions wait for a review slot
  (Open › Waits outside).
  iPhone Duo (2026-12-14, Forge v0.119.0): every page keeps out of the
  outer screen's side status column and the wide inner screen's layout
  follows Decisions › Wide screens; checked on the iPhone Duo simulator
  closed, half open and open. Its five App Store screenshots
  (`design/canvas/store-screenshots-duo.html`) wait for the next version
  (Open › Waits outside).
  Forge v0.122.0 is pinned (2026-12-15), in no build yet and not yet
  checked on the simulator: forge_ui's
  `ChangeTag`, `UnitFigure` and `StatTile.lead`/`fact` replace the app's
  copies (the change tag's text a little darker, by the forge's rule),
  and forge_motion's travelling clips run on through their seam. Since
  1.1.0 went to review, also on main: `program_start` from onboarding's
  plan says `onboarding`, the exercise page's tab labels fit every
  language, and its stage keeps the muscle key while the model has
  failed. The plate carry's new walk waits on the owner's look (Open ›
  Waits on the owner).
- **Next**:
  1. Release 1.1.0 once Apple approves it (sent again after a 3.1.2(c)
     rejection, Open › Waits outside), then create the next version
     and upload the iPhone Duo screenshots (Open › Waits outside).
  2. Google Play: the review of the closed test (Open › Waits outside),
     then its opt-in link to the 12 testers for 14 days (Open › Waits on
     the owner › Google Play).
- **Waits on the owner**: a look at the plate carry's new walk and the
  gear-release animations page; the Analytics custom dimensions in the
  console; trying Slate+ on the phone; rest alert and rest card on the phone; two playback details to
  draw and ask; real-device checks; the closed test's testers joining once
  it is approved (all under Open).
- **Waits outside**: App Review of 1.1.0 and of the cancel-sheet retention
  message, then the creative assets and promoted subscriptions; Google's
  review of the Play closed test; Apple's verification of the trader
  status; the next iOS version, for the iPhone Duo screenshots (Open).

## Product

A workout app for everyone who trains, beginner to advanced. Core loop: pick
or build a program, log today's workout set by set, see progress. Signature:
an interactive 3D body model to browse exercises by muscle and show weekly
training volume.

## Decisions

App-wide decisions only. How each feature behaves is under Feature notes.

- **Identity**: display name GetWorkout, bundle id `com.getworkout.app`
  (permanent), repo `yigit-cuhadar/get_workout`.
- **Environments**: Firebase `getworkout-dev` and `getworkout-prod`,
  Firestore in `eur3`. Debug/profile use dev, release uses prod; no flavors,
  one bundle id.
- **Repository**: public, so no secrets or service account files are ever
  committed. Firebase client config files are not secrets; security rests on
  Firestore and Storage rules.
- **Platforms**: iOS + Android. Admin panel is Flutter web from this repo.
- **Wide screens** (the unfolded iPhone Duo, landscape): Today, Programs
  and Progress lay their cards in two columns (forge `CardColumns`); every
  other page is a centred 600pt column (`PageBody`), clear of the side
  safe area (the owner's pick, 2026-12-14).
- **Language**: en, tr, es, de, fr, pt (Brazilian, code `pt`), it, ja, ko,
  and since 2026-12-12 zh-Hant, pl, nl, ar, he, id, vi, th, sv, da, nb, cs,
  ro, uk, hu; everything beyond en/tr is machine-translated, no native
  review. ar and he are right to left. Left out on purpose: zh-Hans for
  mainland China (ICP filing, Google services blocked) and ru (App Store
  payments closed in Russia). The App Store also gets regional listings
  that reuse an app language's screenshots: en-GB, en-AU, en-CA, es-MX,
  fr-CA, pt-PT (Apple indexes a second locale's keywords in some
  countries, es-MX in the US). Traditional Chinese is code `zh-Hant`
  (settings, `l10n.zh-Hant`, the generator's `lang`, topic
  `announcements_zh-Hant`) and runs as locale `zh_TW` (`app_zh.arb` holds
  the text, gen_l10n requires it beside the empty `app_zh_TW.arb`), so
  dates and Material's texts are Traditional; every Chinese phone, mainland
  ones too, gets it. UI strings via `gen_l10n` ARB files; exercise and
  program text per language (`l10n.<code>`), missing falls back to English.
  Generator texts live in the rules: new texts go into the seed and, on a
  project that already has rules, are published as its next version on top
  of that project's own rules (the import leaves published rules to the
  panel; dev's version 7 and prod's version 6 added the fifteen languages this
  way). The app follows the phone's language (unsupported gives
  English); Profile › Appearance › Language overrides it.
  - Every language: exercise names, training terms, split terms and day
    names stay English; set marks W and D stay; muscles follow that
    language's gym usage; aliases add local search names after the English
    ones. Address: tr sen, es tú (neutral), de du, fr tu, pt você, it tu,
    ja です/ます, ko 해요체, zh-Hant 你 (Taiwan usage), pl ty, nl je, ar
    neutral wording, else the masculine singular, he the infinitive for
    instructions, else the masculine singular, id kamu, vi bạn, th คุณ
    without gendered particles, sv/da/nb du, cs ty, ro tu, uk ти, hu te.
  - Turkish: exercise texts Turkish; program/split names keep the English
    split term ("Upper/Lower 4 Gün"); day names as stored; muscles in gym
    usage (biceps "Ön kol", lats "Sırt"; body measurements keep "Ön kol" for
    the forearm); English terms: set, superset, drop set, circuit, RIR, RPE,
    1RM, Squat/Hinge/Lunge as patterns (the terms are in the ARB files).
  - Privacy policy and terms stay English in every language (the KVKK text
    is Turkish). Announcements use one topic per language, so the panel must
    send a version per language.
- **Countries**: sold where an app language is the main language, both
  stores. en: US, GB, CA, AU, NZ, IE. tr: TR. es: ES, MX, AR, CO, CL, PE,
  EC, VE, GT, CR, PA, UY, PY, BO, DO, SV, HN, NI. de: DE, AT, CH, LU, LI. fr:
  FR, BE. pt: BR, PT. it: IT. ja: JP. ko: KR. zh-Hant: TW, HK, MO. pl: PL.
  nl: NL (BE has fr). ar: SA, AE, QA, KW, BH, OM, EG, JO, MA. he: IL. id:
  ID. vi: VN. th: TH. sv: SE. da: DK. nb: NO. cs: CZ. ro: RO, MD. uk: UA.
  hu: HU. The EU ones need Apple's
  trader status (EU DSA), whose address, phone and email are public on the
  App Store.
- **Accounts**: starts as an anonymous Firebase user. Linking email, Google
  or Apple keeps the uid and data. Signing in to an *existing* account from
  a guest session discards guest data after a warning; no merge. Google
  sign-in uses the platform picker (Android Credential Manager, iOS Google's
  sheet; the admin web build keeps Firebase's popup); closing it returns
  quietly, no error. Sign in with Apple is first on iOS; Android offers
  Google alone (Apple there would need a Services ID).
- **Monetization**: freemium via RevenueCat. Monthly 7.99 USD, yearly 39.99
  USD (regional prices per store), 7-day trial on yearly only.
  - Soft paywall: once at the end of onboarding (after the program
    suggestion), after a free user's 1st, 4th, 7th … workout summary,
    whenever a Premium feature is touched, and from Profile; always
    closable. Which paywall shows comes from RevenueCat offerings, so it
    changes without an app update.
  - Paid traffic: installs attributed to Apple Search Ads campaigns get the
    hard (not dismissible) onboarding paywall, same plans and trial; anyone
    else or anything uncertain gets the soft one. Apple Search Ads only: no
    ATT prompt, no MMP, no Play Install Referrer.
  - A hard paywall locks the app: past onboarding, a user whose current
    offering is hard and who has no Premium (trial counts) gets the
    full-screen hard paywall on every open (cold or from background) until
    trial or subscription, and again if Premium lapses; Restore stays on it;
    it stays open while a purchase awaits approval. Anything unknown
    (entitlement or offering loading, offline, error) lets the user in until
    known or the next open.
  - Premium = program generator, 23 of 29 ready-made programs, and from
    Group 16 (2026-12-01): calculators, the workout's plate breakdown, more
    than 3 saved programs, Strength and Body chart ranges beyond 2 weeks,
    sets per muscle beyond the three most trained and the 12-week volume
    trend, Body chart series beyond weight and body fat, measurement
    comparison against any day but the previous, the Advanced (formerly
    Custom) warm-up scheme, smart progression and the recovery map. Free:
    logging, history, calendar, exercises and custom exercises, the 3D
    model and animations, the summary's comparison, records, the Cardio
    and Steps charts, body measurements and photos with the previous day's
    comparison, the Live Activity and timed-set stopwatch, and later the
    Watch app, widgets and exercise videos. Lock looks and the rules of
    each: Feature notes › Premium scope.
  - A build without a RevenueCat key (`--dart-define=REVENUECAT_IOS_KEY=…`,
    `REVENUECAT_ANDROID_KEY`) uses the fake store in debug/profile and has
    no purchases in release.
- **Backend**: Blaze plan. Cloud Functions do what a client cannot be
  trusted with or cannot do (list: Data model › Cloud Functions). The
  program generator is a rule-based server engine in a Cloud Function, no
  LLM, so rules change from the admin panel without an app update;
  generating needs a connection.
- **Offline**: Firestore's persistent cache is the local database. The
  workout in progress is also kept in a local file so a crash never loses
  sets. Derived numbers are computed from workouts on read where the query
  is small; the only stored summary is `exerciseStats`.
- **Privacy**: minimal. In-app account deletion, privacy policy link,
  analytics and crash reports on by default with an opt-out (Feature notes ›
  Analytics). No age gate, health notice or data export (EU risk accepted).
  Remote Config (paywall A/B test, update and maintenance gate) sends the
  Firebase installation ID for every user, consent or not.
- **Cloud Functions** (`functions/`): TypeScript, 2nd gen, all in
  `europe-west1` (`src/config.ts`; `functionsRegion` in
  `lib/app/functions_region.dart`, used by app and admin panel, must match).
  Every function but the generator's comes from forge's `forge_functions`,
  configured in `src/config.ts`; the generator's are one file per function;
  all exported from `src/index.ts`. Logic takes its Admin SDK access as a
  parameter so `npm test` (lint, build, `node --test`) runs without an
  emulator. Deploying is the Architect's step, never an agent's
  (Operations).
- **Dependencies**: kept current (versions in `pubspec.yaml`,
  `functions/package.json`). Held back: TypeScript at 6.0
  (typescript-eslint lacks 7); `equatable` at 2, only via the `cel` test
  dependency; the `camera_avfoundation` override
  (`third_party/camera_avfoundation`, patched 0.11.1; Feature notes ›
  Body, steps and calculators › Camera orientation) until flutter/flutter#196204 is fixed. Until then do
  not bump `camera` past what 0.11.1 satisfies without re-copying the new
  release and re-applying the `PATCH` lines; once fixed upstream, check the
  iPhone 17 front camera and drop the copy and its `dependency_overrides`
  entry.
- **Notifications**: local for rest end, workout and measurement reminders;
  FCM topic push for announcements.
- **Announcement links**: a pushed announcement may open any app route, so
  the panel can point anywhere without a release; only a same-app path is
  taken; anything else, or a route this version lacks, opens Today.
- **Google Play Console**: personal developer account, so a closed test with
  12+ testers for 14 days precedes production. The app exists (default
  language en-US) and the service account publishes to it. Play billing
  follows the App Store's terms (Feature notes › Subscription and paywall ›
  Store set-up). The Play app signing SHA-1 and SHA-256 and the upload key's
  SHA-1 are on the prod Firebase Android app; App Check's Play Integrity is
  registered on prod, its Cloud project linked in Play Console. Apple
  Developer team A8J42TV74R.
- **Play Console set-up** (2026-12-01): no ads, no advertising ID (the
  manifest removes AD_ID); sign-in details give reviewers a prod email
  account with promotional Premium (LOCAL.md); Health apps: Activity and
  fitness, Nutrition and weight management, each Health Connect read
  permission explained as shown only, never stored; target age 13+; IARC
  "all other apps" with digital purchases; trader status confirmed with
  the Terms URL; account deletion link is the policy's `#delete`. Data
  safety declares, all collected, none shared, encrypted in transit:
  approximate location, name, email, user IDs, purchase history, health
  and fitness info, photos, in-app messages (support), app interactions,
  other user content, crash logs, diagnostics and device IDs; only user
  IDs, purchase history, fitness info and device IDs are required. The
  listing (title, short and full description, icon, feature graphic, the
  App Store screenshots padded to 2:1) is set through the Play API;
  category Health & Fitness; contact getworkout.support@gmail.com and the
  `/support` page.
- **Exercise animations**: every exercise is a skeletal animation on the
  app's own body model, not video; Claude writes them all. How recipes are
  written and checked: `workflow/animations.md`. One recipe file per
  exercise, `content/animations/<id>.json`, carrying its status. A batch
  passing the checks is approved and released without
  waiting for the owner, who reports mistakes later (waiting on PRs slowed
  the work). The recipe (poses, timing, gear) is stored in Firestore next to
  the catalogue and solved on the phone; body models and the solver ship in
  the app. Batches follow equipment families; an exercise gets its correct
  form and its mistakes in the same batch. Gear is designed once: one kit
  per piece of equipment, approved once, named by every exercise using it;
  no exercise draws its own.
- **Admin panel's looks**: its canvases (`design/canvas/admin-rework-1`,
  `design/canvas/admin-rework-2`) hold them; the studio draws no admin
  page (the owner, 2026-12-15).

## Features

Ordered. Tick when merged to main. A finished group is one line; behaviour
is under Feature notes, build history in git. An open item reads: name —
screens — acceptance. Everything else open is under Open.

- [x] Group 1, foundation — scaffold, Firebase, guest start and linking, app shell
- [x] Group 2, the model — 3D renderer, per-muscle colouring
- [x] Group 3, exercises — sync, admin panel and editor, English content, library, detail, custom exercises
- [x] Group 4, programs — builder with supersets and circuits, My programs, weekday schedule, missed-day prompt
- [x] Group 5, workout — active and free workout, rest timer, lock screen (rest and workout), summary, history
- [x] Group 6, progress — calendar, weekly volume, strength, Today tab
- [x] Group 7, programs for everyone — catalog of 29 ready-made programs (6 free), admin program editor, generator (Premium)
- [x] Group 8, body and extras — weight log, measurement day with photos and backup, cardio, steps, calculators, measurement summary
- [x] Group 9, launch readiness — onboarding, notifications, subscription, account deletion and privacy
- [x] Group 10, UX pass — five tabs (Today / Programs / Exercises / Progress / Profile); three paywall layouts for an A/B test (Remote Config `paywall_layout`)
- [x] Group 11, design in code — Slate theme in forge_ui, Forge and app components, every screen by studio group, flow widget tests
- [x] Group 12, analytics — opt-out collection, typed event API, BigQuery export (daily, prod and dev; prod dataset `analytics_565341735`, 425-day default table expiration), admin Dashboard
- [x] Group 13, admin panel rework — panel look, Users, Support inbox, App settings
- [x] Group 14, program generator rebuild — engine and rules on the server, callables, the generator in the app, admin exercise fields, rules editor and simulator; live on dev and prod

Group 15, exercise animations (Feature notes › Exercise animations, whose
"Where it stands" entry is kept current)
- [x] Animated viewer — `forge_model_viewer` reads skins, joins models and plays looped clips
- [x] Recipe files and tools — one `content/animations/<id>.json` per exercise; validator and preview tool (`tool/animation/`)
- [x] Solver on the phone — pose solver and gear builder in Dart (`forge_motion`)
- [x] Recipes in Firestore — the import writes approved recipes to `exercises/{id}/animation/main`, rules, the app reads and caches them
- [x] Animations in the app — Exercise detail's first card (movement and muscles tabs, mistake chips), the workout's play button and sheet, both body models
- [x] All exercises — batches by family, most popular first, each with correct form and mistakes, each batch passing the checks — every live exercise has an approved recipe

Group 16, Premium scope and new features (Feature notes › Premium scope;
looks: `design/canvas/premium-and-ideas.html`). Before release:
- [x] Premium locks — Today's calculators, Strength and Body ranges, Weekly volume, a program's weekly sets, the muscle sheet, Body series, Compare, Warm-up sets — each locked as Premium scope says; paywall, Premium card and `premium_lock_tap` list the new features; "Custom" warm-ups renamed "Advanced"
- [x] Program limit — Programs, builder, ready-made Start and Duplicate, Save as program — a free user saves at most 3 programs; a lapsed one keeps and uses all, adds none
- [x] Plates in the workout — set panel, Bar and plates — one-side bar strip under the values (Premium), collapsible to "Plates", a settings switch hides it; free sees a placeholder row
- [x] Rest Live Activity under 160 pt — lock screen — next set left, countdown right, bar and buttons under (simulator 2026-12-01; the phone check waits under Open)

After release:
- [x] Strength card pick — Progress — Automatic is the catalogue's most popular exercise with an e1RM trained in the last 8 weeks; a chip opens the list; the pick is saved to settings
- [x] Exercise thumbnails — every exercise list and picker — a still pose of the exercise's animation, rendered by a tool and bundled, the user's body
- [x] Smart progression (Premium) — workout card, Profile › Workout › Progression — rules, modes and steps as Premium scope says; free users see a closable card
- [x] Timed sets — set panel, Live Activity, Android notification — stopwatch with Pause and Stop for duration types
- [x] Two-toned sets per muscle — Weekly volume, a program's weekly sets, generator preview — main sets dark, half the assisting sets light; counting unchanged
- [x] Recovery map (Premium) — Today card — the model coloured ready, recovering, tired

Later (owner's list):
- Health improvements.
- Apple Watch improvements.
- Home screen widgets.
- Streaks, weekly goals, achievements and the like.
- Quick routines and templates outside programs.
- Exercise images and videos (beyond the animations of Group 15).
- Rest set per series.

## Open

Everything still open, each item once; an item goes when done. Settled
behaviour and traps are under Feature notes.

### An agent can do now

- **Italian's exercise-page screenshot** (`store/screenshots/it/`) shows
  the tab "Come si esegue" clipped; the app says "Esecuzione" since
  2026-12-15. Retake it (`workflow/store-screenshots.md`) before the next
  version's store content goes in.
- **Onboarding redesign** (2026-12-11): the owner's picks of
  `design/canvas/onboarding-redesign.html` (its row in
  `design/decisions.md`) are built on Forge v0.114.0 and checked on the
  iOS simulator; left: an Android check on the emulator.
- **Forge v0.112.0 and v0.113.0 on devices and in the panels**
  (2026-12-11): their functions and admin panel are deployed to dev and
  prod. Left, the device checks: announcements followed on the resume
  after the APNs token arrived (allow, then background and back); the
  Live Activity: a rest button pressed after the rest's stale date
  changes nothing, swiped away then back to the app it returns, a press
  with the app killed applies when the app is opened within 4 h
  (`workoutIdleLimit`) and is dropped after; Manage subscription opens
  RevenueCat's Customer Center for a subscriber (on since 2026-12-14),
  its cancel path offering the free month, and the store's page where it
  cannot show. In the panels: Sync from RevenueCat and the refunds
  and billing issues card.
- **Large text beyond Today and Progress** is still unchecked screen by
  screen; the muscle rows that overlapped are fixed (Forge v0.84.0's
  BandBar). Each accessibility feature checked across the common tasks
  (Larger Text, VoiceOver, Reduced Motion, contrast) can then be added to
  App Store Connect's accessibility labels, which declare only Dark
  Interface (Feature notes › Subscription and paywall › App Store listing).
- **Screens with fuller data** (`tool/seed_demo.dart` fills a dev account):
  Body with several weigh-ins, measurement days and photos; the
  past-workout band's four figures; the Cardio distance tile ("18.4 km" may
  wrap).
- **Animations, rig**: compare with Tripo's rig, only if Blender's weights
  prove too weak.
- **App Check**, per project: add each debug build's token on dev. The
  owner's call (2026-12-15): look at enforcing once 1.1.0 has been out a
  few days, Storage and the app's callables first, by the console's
  verified share per product (Cloud Monitoring's
  `firebaseappcheck.googleapis.com` metrics show only Authentication: on
  prod 35 requests to 2026-12-15, all valid); then add
  `enforceAppCheck: true` to the app's callables (Feature notes › Account
  and privacy › App Check).

### Waits on the owner

- **Gear that leaves the hands** (2026-12-15): six approved recipes
  changed, waiting for the owner's look on `design/canvas/gear-release.html`
  (published as https://claude.ai/artifact/Gxdxf6b9kfjpqxpqKLgLae)
  (loops in `design/canvas/gear-release/`). The medicine ball slam
  bounces and is picked up in a flat-back squat (its unshown face-bounce
  mistake is shown; the rounded back is now at the pick-up); the wall ball
  flies to target height and is caught; the chest pass and the
  rotational throw rebound off a wall (the `wall` kit; the chest pass's
  "too close" mistake is shown, its view turned to -78°); the dumbbell
  bench press's dropped dumbbells and the stability ball back extension's
  rolling ball are shown. New kits `medicine_ball_thrown`,
  `dumbbells_dropped`, `stability_ball_rolling`. Nothing is imported and
  no thumbnail rendered: once approved, an agent renders the six
  exercises' thumbnails, commits them and imports to dev and prod (no
  app build needed, the solver is unchanged); a pick the owner rejects
  goes back as `fix`.
- **Plate pinch carry's new walk** (2026-12-15): Forge v0.122.0 lets a
  travelling clip run on through its seam, so feet stay with the floor
  (drift from up to 26 cm to under 4 mm) and correct form and the palm
  mistake lock their knees (pelvis 3 cm higher; the shuffle mistake keeps
  them bent, the owner's call). The owner looks at it first on
  `design/canvas/plate-carry-walk.html` (published as
  https://claude.ai/artifact/KdqeWidgsAb9ipw1piekP6). Once approved:
  render its thumbnails again, import to dev, and to prod once a build
  with v0.122.0 is out (the phone solves recipes itself).
- **Analytics custom dimensions** (2026-12-15), in the console on prod
  only (Admin › Custom definitions; dev is test data): no API route is
  open, as the Firebase CLI's token lacks `analytics.edit` and Google
  blocks that scope for gcloud's own client. Event-scoped: `obstacle`
  (`onboarding_obstacle`), `moment` (paywall events), `plan`
  (`paywall_purchase`), `feature` (`premium_lock_tap`), `step`
  (`onboarding_step`), `source` (`program_start`, workouts); user-scoped:
  `goal`, `level`, `days_per_week`, `premium`, `acquisition`. Optional
  metrics: `duration_min` and `sets` of `workout_complete`. BigQuery
  already holds every parameter; registering only adds ready reports,
  from that day on.

- **Slate+ on the phone** (2026-12-04): built, and seen on the simulator
  with demo data: Today, the workout header, Progress in light and dark,
  Strength, Body, the exercise page's Performance. Not looked at: the
  workout summary's figures, large text, Weekly volume's 12-week trend and
  a chart range beyond 2 weeks.

- **Paywall benefits test in the console** (2026-12-11): create the
  `paywall_benefits` Remote Config parameter (`rows`, default) and its A/B
  Testing experiment (arms `rows` and `table`, goal `paywall_purchase`) on
  dev and prod once the redesign is released (`paywall_layout`'s console
  default is `b` on both since 2026-12-12). The admin panel can set the
  parameter after its next deploy (no tool in `tools/` does); experiments
  are console-only.

- **Universal Links / App Links** (2026-11-29, later): web links such as a
  shared program opening the app there. Needs a domain (Firebase Hosting can
  serve it), `apple-app-site-association`, `assetlinks.json`, Associated
  Domains on iOS, an intent filter on Android; reuses the push deep links'
  allowed routes. The owner says when.
- **Review marks on the owner's prod account** (2026-11-27): it has the
  admin claim (shows animations under review), and the 271 animated
  exercises are its favourites to tell them apart. The owner says when the
  favourites, or the claim, should go.
- **Playback details, to be drawn and asked** (an agent draws the rows
  first): whether pause and half speed survive a chip change (currently
  yes) and whether a speed change restarts the loop (currently yes).
  Feature notes › Exercise animations › In the app.
- **Animations on the owner's phone**: speed and feel (60 fps).
- **Draft animations in the rules**: `firestore.rules` lets any signed-in
  user read draft documents (the app shows them to admins only); narrowing
  to the admin claim is a rules deploy the owner has not asked for.
- **Generator rules**, for the owner to tune in the panel: known gaps under
  Feature notes › Programs › Program generator.
- **Generator offline** is not tried on a device (the simulator cannot go
  offline on its own).
- **Health on a real device**: health cardio sessions; users who allowed
  steps before #118 are asked for workouts only through Allow access again; the
  real Apple Health / Health Connect prompts.
- **Google sign-in**: a completed native sign-in, guest link and re-sign-in
  on both platforms.
- **Body photos, not confirmed on a device**: camera permission denial
  text, the ghost's alignment (front previews mirrored, saved photos not),
  retake, restore from the bucket, iOS backup exclusion; the patched
  `third_party/camera_avfoundation` (Decisions › Dependencies) on an iPhone
  17. A measurement day's four photos did upload from the owner's iPhone
  (2026-11-18).
- **Subscription trial** not checked: the owner's Apple ID already
  subscribed in the group, and the dev sandbox tester's sign-in looped after
  the verification code (2026-11-24).
- **Workout on the lock screen (iOS)**: on a phone (2026-11-30) the rest
  stayed at 0:00 and its notification did not come; both were changed the
  same day and wait for a phone check, as does the rest card's new layout
  (2026-12-01, under 160 pt; it was cut at top and bottom). Not checked: a tap with the workout
  page under the picker or paywall, below iOS 17.
- **Notifications, not verified**: a tap on a push on iOS;
  `Notifications.openSettings` (reminder tiles' "open settings") on either
  platform; where the iOS steps hint's "Open Settings" (`app-settings:`)
  lands on a device.
- **Legal pages** are not reviewed by a lawyer.
- **Native check of the new languages** (optional): a native speaker's pass
  over the ARB file, store text and a sample of exercises for every
  language but en and tr.
- **Google Play** (Decisions › Google Play Console): the 12 testers of the
  email list "GetWorkout testers" (13 with the owner; all are license
  testers, so their purchases are test purchases) join the closed test from
  its opt-in link once Google approves it; after 14 days the owner applies
  for production access. A purchase, a renewal and a
  restore are tried on an Android phone with a license tester, as on iOS.

### Waits outside

- **App Review of 1.1.0** (sent 2026-12-12; manual release, no phased
  release; rejected 2026-12-15 under 3.1.2(c), the trial outshining the
  billed amount, and sent again with the paywall's prices fixed): with it, the second versions of the subscription group and
  both subscriptions (their descriptions in every language). Once approved,
  release it by hand for everyone at once and add the countries of
  Decisions › Countries outside the EU to the app (the EU waits on the
  trader status); Google Play gets the same countries at its production
  release.
- **Apple's verification of the trader status** (EU DSA), sent by the
  owner 2026-12-01, before the EU countries of Decisions › Countries: App Store Connect › Business › Complete Compliance
  Requirements, as a trader with the Apple account's address (Altınay Cad.,
  Seyran Apt. No:90/12, 34418 İstanbul; the legal pages give the same),
  the owner's phone and getworkout.support@gmail.com. An agent fills the
  form; the owner enters the email and SMS codes and uploads the
  identification documents of its last step, without which nothing is
  saved.
- **iPhone Duo screenshots** (`store/screenshots/en/duo/`,
  `workflow/store-screenshots.md` › iPhone Duo): App Store Connect takes
  them only on an editable version, and 1.1.0 is in review. Once the next
  version exists, upload them to its en-US `APP_IPHONE_DUO` set with
  `tools/asc_screenshots.py`; other languages have none yet. They earn
  the "made for iPhone Duo" mark.
- **Google's review of the Play closed test** (sent 2026-12-01): the alpha
  rollout of 326 and the first App content declarations, store listing
  and store settings. Record the result here and in Now.
- **App Review of the cancel-sheet retention message** (sent 2026-12-14,
  its own submission; Feature notes › Subscription and paywall › Manage
  subscription).
- **Creative assets and promoted subscriptions** (Feature notes ›
  Subscription and paywall › App Store listing), behind the two reviews
  above: Apple takes no third submission while two are in review. Once one
  ends, submit the draft holding `header.png` and `search.png` (Asset
  Library). Once 1.1.0's subscription changes are approved, an agent
  uploads `promo_yearly.png` and `promo_monthly.png` as the subscriptions'
  images (`subscriptionImages`; refused while a change is pending review)
  and submits them with the two promoted purchases.
- **Android, unchecked**: what the emulator could not show (Feature notes ›
  App shell, settings and onboarding › Android) waits for a real Android
  phone, at the latest the closed test's.
- **Android, first topic subscription**: on a fresh emulator install it
  failed twice with "FCM Registration failed" and succeeded at the next
  resume. If real devices show it too, retry shortly after the failure.

Reference: read only what the work at hand needs.

## Operations

Paths are from the app root; `tools/` is the forge's, run from the forge root.

- **Run**: `flutter run` (environments: Decisions). Admin panel: `flutter
  run -d chrome -t lib/main_admin.dart` against dev, with an admin-claim
  account (`tool/set_admin.sh`).
- **Checks before a commit**: `dart format lib tool test && flutter analyze
  && flutter test`; in `functions/`, `npm test`. CI repeats both.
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
  `REVENUECAT_IOS_KEY`, `REVENUECAT_ANDROID_KEY`, `REVENUECAT_SECRET_KEY`, `RC_WEBHOOK_AUTH_dev`,
  `RC_WEBHOOK_AUTH_prod`, `PLAY_SERVICE_ACCOUNT_JSON`,
  `ANDROID_UPLOAD_KEYSTORE_get_workout`,
  `ANDROID_UPLOAD_KEYSTORE_PASSWORD_get_workout`, and a copy of
  `SUPPORT_GMAIL_APP_PASSWORD`. Firebase Functions secrets, per project:
  `REVENUECAT_WEBHOOK_AUTHORIZATION`, `APPLE_SIGN_IN_KEY`,
  `SUPPORT_GMAIL_APP_PASSWORD`, `REVENUECAT_API_KEY` (Data model › Cloud
  Functions).
- **Google access token**: `tool/` scripts that reach a Firebase project
  read `GOOGLE_ACCESS_TOKEN`; how to get one, account ids and the owner's
  device are in the forge's `workflow/release.md` and its local notes file.
- **Local prerequisites**: Flutter 3.50.1 (`.github/workflows/ci.yml`); for
  the animation tools Blender 5.2 at `/Applications` and python3 with numpy
  and Pillow.

## Vocabulary

Stored as string codes. The lists are the enums of
`lib/features/exercises/domain/vocabulary.dart` (exercise fields) and
`functions/src/generator/vocabulary.ts` (generator's: goal, generatorTier,
sensitiveArea, focusArea, equipmentStyle, slotRole). What the lists do not
say:

- **muscle**: 18 codes, equal to the body model's groups. Muscles the model
  lacks go to the nearest group (rhomboids → `trap`, serratus → `pec`, neck
  → `trap`, tibialis → `calf`, rotator cuff → `rear_delt`, brachioradialis
  → `forearm`). Hip flexors have no group; a hip flexor stretch is filed
  under `quads` (rectus femoris). The custom-exercise and user-library
  readers skip unknown codes, so a newer version's documents load without
  them; the catalogue's reader does not — an exercise carrying a code this
  build has never heard of is dropped from the library whole (search,
  filters and the model lose it; programs and history fall back to their
  stored name). So a new code is published only once the release carrying
  it is live and `min_version_ios`/`min_version_android` are raised.
- **equipment**: `box` is any plyo box, step or raised surface;
  `back_extension_bench` covers back extension and GHD benches.
  `bodyweight` means no equipment, so it is only ever listed alone.
- **laterality**: a `unilateral` set is logged once and means "per side".
- **position**: `supported` is on the arms (dips, L-sit, ring support),
  `inverted` is head down (handstands).
- **generatorTier**: how good an exercise is for a generated program, among
  exercises of its own equipment: `staple`, `standard`, `fallback` (only
  when nothing better fits), `never`.
## Data model

Firestore. Server timestamps; client-generated ids. Field limits and write
rights: `firestore.rules`.

### Content (read: any signed-in user, guests included; write: admin claim)

**`exercises/{id}`**

| Field | Type | Notes |
|---|---|---|
| `status` | `draft` \| `live` \| `retired` | Clients read all, show only `live`; never hard-deleted |
| `loggingType`, `mechanic`, `laterality`, `level`, `force`, `movementPattern`, `position` | code | |
| `grip`, `gripWidth` | code? | |
| `equipment` | code[] | 1+ |
| `equipmentAlternatives` | `{items: code[]}[]`? | 0-3 other sets, each 1+ codes, none equal to `equipment` or each other; doable with `equipment` or any one set. Content files write `code[][]`; Firestore has no arrays of arrays, so the import stores `{items}` |
| `mainMuscles` | code[] | 1-2 |
| `secondaryMuscles` | code[] | 0-4 |
| `family` | string | Groups variations, e.g. `bench_press` |
| `familyRank` | int | Easier → harder within the family |
| `pinnedAlternatives`, `excludedAlternatives` | id[] | Admin overrides of the computed list |
| `defaultRestS` | int | |
| `incrementKg` | number? | "Add weight" step; import stores a double, the admin panel (web) an int for whole numbers, so readers accept both and hashing treats `2` and `2.0` alike |
| `popularity` | int | Lower sorts first |
| `generatorTier` | code | Generator only; absent counts as `standard` |
| `stressAreas` | code[]? | 1-5 sensitiveArea codes; the generator never gives the exercise to a user who marked one. Absent is none |
| `l10n.<lang>` | map | `name`, `aliases[]`, `setup[]`, `execution[]`, `mistakes[]`, `safety?`, `cues[]` |
| `updatedAt` | timestamp | Clients sync incrementally on this |
| `contentHash` | string | SHA-256 written by the import; a mismatch marks a document edited elsewhere |

Alternatives are computed on device: same main muscle and movement pattern,
the user's equipment first (fits via `equipment` or any alternative set),
then popularity; pinned first, excluded removed. Variations: same `family`,
by rank.

**`exercises/{id}/animation/main`**: `recipe` (compact JSON text, since a
recipe is full of arrays of arrays), `updatedAt`, `contentHash`. Format:
forge_motion's library documentation. The import writes it from
`content/animations/<id>.json` only while status is `approved` (deletes it
otherwise), dropping the file's `status`, `note` and unapproved mistakes.
Muscles are the exercise's own.

**`animationKits/main`**: `kits` (compact JSON text of the approved kits in
`content/animations/_kits.json`, stored once for all recipes), `updatedAt`,
`contentHash`.

**`programs/{id}`** (catalog card): `status`, `premium`, `level`, `goal`,
`daysPerWeek`, `lengthWeeks?`, `equipment[]`, `minutes` (`{min, max}`),
`dayList[]` (`{name, exercises}`, so a locked premium program lists its
days), `equipmentProfile` (`full_gym` \| `home_gym` \| `dumbbells` \|
`bodyweight` \| `bands`, for filtering; every exercise fits it directly or
via an alternative set), `order` (unique int, default sort),
`l10n.<lang>.{name, summary}`, `updatedAt`, `contentHash`. `equipment`,
`minutes`, `dayList` are computed and checked by the content validator; a
card without readable `minutes`/`dayList` shows without them. Seeded from
`content/programs/<id>.json` (card and `days` together).

**`programs/{id}/detail/main`**: `days[]` (shape below, no `targetKg`),
`updatedAt`, `contentHash`. Readable when not premium or the reader has an
active entitlement.

### Per user (read/write: owner only)

**`users/{uid}`**: `profile` (goal, level, daysPerWeek, equipment[], sex,
birthYear, heightCm, weightKg, targetWeightKg), `settings` (units,
effortScale, askEffort (absent = true), weekStart and language (absent or
unknown = automatic), restTimer, warmups, seenTips[], keepScreenOn, bar and
plates (only while customised), platesInWorkout (only when off),
platesCollapsed (only when collapsed), stepGoal, reminder times,
trackedMeasurements[], analyticsConsent), `favoriteExerciseIds[]`,
`activeProgram` (`programId`, `schedule` (ISO weekday `"1"`-`"7"` → program
day index; 1-7 entries, a day may be on several weekdays or none),
`nextDayIndex`, `nextDate` `YYYY-MM-DD`, `movedFrom?` `YYYY-MM-DD` (the
next day's planned date before it was moved earlier; training weekdays up
to it rest), `startedAt` device-clock timestamp). Legacy: an
`activeProgram` with `weekdays[]` instead of `schedule` reads as those
weekdays doing the days in turn; the next write replaces it. Old documents
may hold `exerciseNotes`, which nothing reads.

**`users/{uid}/customExercises/{id}`**: `name`, `loggingType`,
`mainMuscles[]`, `secondaryMuscles[]`, `equipment[]`, `note`. Max 500.

**`users/{uid}/programs/{id}`**: `name` (1-60 chars), `origin` (`own` \|
`catalog` \| `generated`), `sourceId?`, `lengthWeeks?` (1-52), `days[]`
(1-7), `premium?` (true on a copy of a premium ready-made program and its
duplicates; Feature notes › Programs), `updatedAt`. Starting a catalog
program copies it here, so catalog edits do not change it.

- `days[]`: `name` (≤40 chars, may be empty), `items[]` (1-20)
- `items[]`: `exerciseId`, `sets` (1-10), `repMin`/`repMax` or `durationS`,
  `restS`, `targetKg?`, `group?` (same letter = superset of 2 or circuit of
  3+; rest runs after the last item of each round)

**`users/{uid}/workouts/{id}`**: `startedAt`, `finishedAt`, `programId?`,
`dayIndex?`, `name`, `note?`, `exerciseIds[]` (for lookups), `exercises[]`.

- `exercises[]`: `exerciseId`, `name`, `loggingType`, `mainMuscles[]`,
  `secondaryMuscles[]` (copied so history survives edits and deletions),
  `group?`, `note?`, `sets[]`
- `sets[]`: `type`, `weightKg?`, `reps?`, `durationS?`, `toFailure`, `rir?`,
  `note?`, `drops[]?` (`weightKg`, `reps`), `done`

**`users/{uid}/exerciseStats/{exerciseId}`**: `records` (`heaviestWeight`,
`bestE1rm`, `bestSetVolume`, `mostReps`, `longestDuration`; each `value`,
`date`, `workoutId`), `last` (`date`, `workoutId`, `sets` of the latest
workout: "last time"), `history[]` (one point per workout: `date`,
`workoutId`, `bestE1rmKg?`, `volumeKg`, `set`, `workoutName`). `set` is the
set that made the record, or the workout's best working set. Rebuilt from
that exercise's workouts whenever one is edited or deleted; stats lacking
`set`/`workoutName` are rebuilt when their Strength page opens.

**`users/{uid}/cardio/{id}`**: `type`, `date`, `durationS`, `distanceKm?`,
`calories?`, `avgHeartRate?`, `incline?`, `note?`.

**`users/{uid}/bodyEntries/{id}`**: `date`, `weightKg?`, `measurements` (cm:
neck, shoulders, chest, waist, abdomen, hips, left/right upper arm, forearm,
thigh, calf; body fat is derived from them and the profile, never stored),
`photos` (`front` \| `right` \| `left` \| `back` → storage path, which
holds the revision; see Storage). A quick weight log has only `weightKg`; a
measurement day fills all three.

**`users/{uid}/devices/{installId}`** (admin panel's Devices and test
announcements; written by the app, read by admins and functions, never by
the app): `model`, `platform` (`ios` \| `android`), `osVersion`,
`appVersion`, `pushToken?` (FCM token, absent while none), `lastSeenAt`
(server time, also the token's update time). `installId` is random, made on
first run, kept in the app's support directory: survives updates, a
reinstall gets a new one. When the app writes: Feature notes › Admin panel.

**`users/{uid}/feedback/{id}`** (Help & feedback): `uid`, `email?` (reply
address), `message`, `source` (`profile` \| `rating`), app version and
device details, `status` (`open` \| `replied` \| `closed`; panel shows
`open` as New), `createdAt`, `lastReplyAt` once replied (by
`sendSupportReply`). The owner, guests included, may only create; admins
read via collection group `feedback` (index in `firestore.indexes.json`)
and change only `status`.

**`users/{uid}/feedback/{id}/replies/{requestId}`**: `message`, `to`,
`subject`, `status` (`sending`, `sent`, `failed`), `sentBy`,
`sentByEmail`, `requestedAt`, once sent `sentAt` and `messageId` (SMTP
Message-ID). Written only by `sendSupportReply`; admin-readable.

Account deletion and guest cleanup remove everything under `users/{uid}`,
including later-added subcollections.

### Server-written

**`entitlements/{uid}`**: `premium`, `expiresAt` (Firestore timestamp; the
webhook converts), `productId` (absent when no event named one),
`lastEventMs` and `lastEventIds` (ordering, redelivery). Written only by
the RevenueCat webhook, the admin panel's Grant, Revoke and Sync Premium
(`adminGrantPremium`, `adminRevokePremium`, `adminSyncPremium`, rewriting
it from RevenueCat) and `tool/set_premium.sh` on dev; owner-readable.
Rules read only `premium` and `expiresAt`.

**`announcements/{requestId}`**: `locale`, `title`, `body`, `audience`
(`everyone` \| `free` \| `premium`; absent = everyone), `link?` (app path;
absent: Today), `status` (`scheduled`, `sending`, `sent`, `failed`,
`cancelled`), `sentBy` (uid), `senderEmail?` (absent on older rows; history
shows the uid), `requestedAt`, `scheduledFor?`, once sent `sentAt` and
`messageId` (FCM), once cancelled `cancelledBy`, `cancelledAt`. Written only
by `sendAnnouncement`, `sendScheduledAnnouncement`, `cancelAnnouncement`;
admin-readable. Tests are not recorded.

**`generator/rules`** (Admin SDK only, no client access): `version` (int
from 1), `publishedAt`, `publishedBy` (uid, or `import` for the seed),
`publishedByEmail`, `note?`, `restores?` (version a restore brought back),
`rules`. Every publish also writes it as write-once
`generator/rules/versions/{n}`. Seeded from `content/generator/rules.json`;
shape of `rules`: validator in `functions/src/generator/rules.ts`; what
each part does: Feature notes › Programs.

**`generator/options`** (read: any signed-in user; written with every
publish): what the app needs to ask the generator's questions: rules
`version`, splits with the answers each fits, session lengths, how many
focus and skip areas may be picked, each area's muscles (so pickers paint
and take taps for exactly the muscles the rules act on).

### Storage

`users/{uid}/photos/{entryId}/{pose}-{revision}.jpg`, revision = capture
time in ms (a retake is a new file; the old one is deleted): owner only,
JPEG, max 5 MB.

### Cloud Functions

Exported from `functions/src/index.ts`, configured in
`functions/src/config.ts`. Inputs, outputs and refusal codes
(`details.reason`, mapped by app and panel) are in each function's file,
shared ones in the forge's `packages/forge_functions/src`; below is only
what the code cannot say. Admin functions need the `admin` custom claim,
set by `tool/set_admin.sh` (Operations › Google access token).

- `guestCleanupNightly` (scheduled): deletes, as `deleteAccount` does,
  every guest (no linked provider) unused for 90 days and without
  `entitlements/{uid}`; this also removes guests left behind by signing in
  to an existing account.
- `revenueCatWebhook` (HTTPS, secret `REVENUECAT_WEBHOOK_AUTHORIZATION`):
  writes `entitlements/{uid}`; Feature notes › Subscription and paywall.
- `deleteAccount` (callable): for the caller deletes `users/{uid}`
  recursively, `entitlements/{uid}`, Storage `users/{uid}/`, then the auth
  user last, so a partial failure can be retried; each step succeeds when
  nothing is left. A non-guest must have signed in within 5 minutes. With
  a fresh Apple authorization code it first revokes the user's Apple
  tokens, with a client secret signed by secret `APPLE_SIGN_IN_KEY` (the
  .p8 of key W3KP8AP8K2; team, key, client id in `config.ts`); if Apple
  refuses, nothing is deleted. After the auth user is gone it deletes
  `entitlements/{uid}` again, so a racing webhook event leaves nothing;
  later events skip the uid. RevenueCat keeps its customer and events
  until the store subscription (the user's to cancel) ends.
- `sendAnnouncement`, `cancelAnnouncement` (admin callables),
  `sendScheduledAnnouncement` (Cloud Tasks queue function): push to the
  audience's FCM topic (`announcements_<locale>`, plus `_free` or
  `_premium`), recorded in `announcements/{requestId}`. Optional `link`
  must be an app path (forge's `isAppLink`: one leading `/`, not `//` or
  `/\`, no whitespace, control char or backslash, ≤256 chars, `%` escapes
  decoding as UTF-8); sent as FCM `data.link` on immediate, scheduled and
  test sends; a reused request id with another link is refused. Idempotent
  per request id: never sent twice. Only an FCM error that certainly means
  not accepted records `failed` (a retry of the same id may resend); any
  other error leaves it `sending`, never sent again; different text needs a
  new id. Scheduled (1 minute to 30 days ahead, Cloud Tasks' limit) = a
  Cloud Task named after the request id, which sends only a request still
  `scheduled` (so cancelled or double-delivered sends nothing); a failed
  send is recorded, never retried. A test goes only to the caller's own
  devices' push tokens (`users/{uid}/devices`), not recorded.
- `sendSupportReply` (admin callable, secret `SUPPORT_GMAIL_APP_PASSWORD`,
  the Gmail app password of getworkout.support@gmail.com): emails the reply
  via Gmail SMTP from that address to the thread's `email`, stores it under
  `replies`, sets the thread `replied` (or `closed`) with `lastReplyAt`.
  Idempotent like `sendAnnouncement`: only a failure certainly before
  handover records `failed`; timeouts and dropped connections leave it
  `sending`, never resent.
- Users pages (admin callables; workout fields are the app's,
  `functions/src/users/extras.ts`; secret `REVENUECAT_API_KEY`, a v2 key; a
  RevenueCat 403 = key lacks the permission): `adminListUsers`,
  `adminFindUser`, `adminGetUser`, `adminGrantPremium`,
  `adminRevokePremium`, `adminSyncPremium` (the user page's "Sync from
  RevenueCat"), `adminSetAdmin`, `adminDeleteUser`. Grant and revoke also
  rewrite `entitlements/{uid}` from RevenueCat at once. The list reads
  and sorts every Auth user per call (Auth lists in no useful order; fine
  to tens of thousands). Premium tag follows RevenueCat, else the server's
  record. Grant = RevenueCat promotional `premium`; revoke ends only
  promotional grants; store subscriptions are never touched. A changed
  admin claim reaches the token within an hour; an admin cannot demote or
  delete themself. `adminDeleteUser` runs `deleteAccount`'s steps but
  cannot revoke Apple tokens (no fresh code) or cancel a store
  subscription. Password reset email is Firebase Auth's own.
- `generateProgram` (callable, `functions/src/generator`): a program from
  the user's answers, published rules and live exercises. Active
  entitlement only; an admin always may, and may send unpublished rules and
  ask why each exercise was picked. Cached per instance: rules 60 s, live
  exercises 5 minutes, so changes show after that. Feature notes › Programs.
- `generatorRulesGet`, `generatorRulesCheck`, `generatorRulesPublish`,
  `generatorRulesHistory` (admin callables, `functions/src/generator`). A
  publish not based on the current version is refused as stale; it writes
  `generator/rules`, its version copy and `generator/options` in one
  transaction.
- `appSettingsGet`, `appSettingsPublish`, `appSettingsHistory` (admin
  callables): the Remote Config template, only the keys of the app's
  defaults (`appSettingsConfig.keys` in `config.ts`). A publish writes only
  changed keys' default values, keeping conditional values, other
  parameters, groups and conditions; refused as stale if the template
  changed since loading, and as locked for a key whose default is an
  experiment, rollout or personalization. The version description
  (`Admin panel · <email>[ · restores version N]`) is how history knows the
  publisher: the Admin SDK's user is the service account.
- `dashboardNightly` (scheduled), `dashboardRange`, `dashboardRefresh`
  (admin callables; workout metrics are the app's,
  `functions/src/dashboard/metrics.ts`): the admin Dashboard; Feature
  notes › Analytics.

## Design

Looks live only in the two studios; design changes are made there. Studio
rules: the forge's `workflow/design.md`. Here: only what was decided; what
is owed is under Open.
- GetWorkout Studio, `design/studio.html` (published copy:
  https://claude.ai/artifact/XKdF4DvQ45TLQ1kbbEEdyf): preset tokens,
  rules, components, every screen and state. `lib/app/theme.dart` is
  hand-written to follow it; no tokens file.
- MobileAppForge Studio, the forge's `design/studio.html` (an earlier
  account's published copy: https://claude.ai/artifact/3sVc23xpHbAVAA5kDqax61):
  shared Forge components; each card is that component's rule.

Every batch's picks, with its canvas: `design/decisions.md`.

Rules still binding that the studio does not show:
- Colours muted; black is not a default accent; plates' competition colours
  are the one exception.
- Forge owns theme engine, type scale, controls, cards, feedback states; the
  app keeps its product's own (set bubbles, set panel, exercise cards, what
  calendar marks mean).
- An edit form has Save in the top bar; an action ending or starting a flow
  is a full-width button in the Scaffold's bottom bar (so a snackbar sits
  above it).
- Choice pickers are bottom sheets, a time the system picker; confirmations
  are dialogs, Cancel the secondary button.
- A locked control stays full colour with a lock and opens the paywall.
- Every menu row has an icon.
- Loading shows inside each loading component, never a page spinner.
- A state no board draws uses the standard forms (EmptyView, SectionCard's
  loading and error, the button's loading, a snackbar) and is drawn in the
  studio afterwards.
- A setting's default option is labelled "(default)".
- Dates carry the year only when not this year.
- Opening focuses the field in the workout, exercise and cardio note
  sheets, the Bar weight dialog, the plate dialog's weight and the
  builder's Rename dialog; Save as program, the new custom exercise page
  and the set sheet's note open unfocused.
- A widget with more than one reasonable look is picked by the owner from
  drawn variants (the forge's `workflow/design.md`).

## Feature notes

How each feature behaves, by area. Read the area you touch; keep it true.
Looks and screen text are in the studio and ARB files.

### Subscription and paywall

- **Subscription wiring**: `forge_purchases`, entitlement `premium`.
  RevenueCat when the platform's public SDK key is passed by `--dart-define`
  (`REVENUECAT_IOS_KEY`, `REVENUECAT_ANDROID_KEY`; never committed); else the
  fake in debug/profile (steered by the debug-only "Fake store" rows on
  Profile); else, in release, `UnavailableBackend` (nobody Premium, paywall
  says purchases are not available yet). The signed-in uid is the RevenueCat
  user (guests too; linking keeps it), identified at startup and on every
  auth change, retrying failures.
- **Premium gate**: `context.watchPremium()` (unknown / free / premium) for
  locks; `await context.requirePremium()` before a premium feature
  (`lib/features/subscription/presentation/premium.dart`). Unknown never
  shows a paywall or lock. Client value is UI only; paid data is enforced by
  `entitlements/{uid}` in the rules.
- **Client vs server Premium**: only `revenueCatWebhook` (dev and prod)
  and the panel's Premium actions write `entitlements/{uid}`, so they can
  disagree: the fake never reaches
  the server, a real purchase arrives seconds to minutes later. Features
  treat a server refusal of premium content as locked, whatever the client
  says. On dev, `tool/set_premium.sh` writes the entitlement for demos.
- **RevenueCat webhook** (forge
  `packages/forge_functions/src/revenuecat_webhook.ts`; per-event writes and
  the `{reason}` in every response, shown in RevenueCat's delivery log, are
  in that file and its tests, built on the docs' sample events). Contract:
  https://www.revenuecat.com/docs/integrations/webhooks,
  https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields,
  https://www.revenuecat.com/docs/integrations/webhooks/sample-events
  - Auth: `Authorization` must equal the Functions secret
    `REVENUECAT_WEBHOOK_AUTHORIZATION` exactly (whole dashboard value, e.g.
    `Bearer <random>`), else 401. Header and body never logged. Function is
    public: RevenueCat has no Google credentials.
  - Only 200 counts as delivered; anything else is retried ~5 times over 80
    min. So handled and ignored events (TEST, unknown types) answer 200;
    only an Auth or Firestore failure answers 500.
  - Sandbox and production events alike: App Review and TestFlight buy in
    the sandbox against prod, and that must unlock server content. A uid
    unknown to the project's Auth (other project's, deleted account) is
    skipped and its `entitlements/{uid}` deleted; anonymous RevenueCat ids
    are never written.
  - Grants and refunds: only events naming `premium` count (the temporary
    grant names none). A grant never shortens known Premium. Cancellation
    keeps Premium to period end; only a refund (`cancel_reason`
    CUSTOMER_SUPPORT) or EXPIRATION ends it, and not when for a product
    other than the stored `productId` while stored Premium still runs (plan
    switch). Billing issue runs to end of grace period; temporary grant 24 h.
    Missing expiry is lifetime only for NON_RENEWING_PURCHASE. TRANSFER
    moves the old uids' known Premium to the new uids.
  - Order and redelivery: events may be late, out of order or duplicated
    (`lastEventMs`, `lastEventIds`): newer replaces the state, older only
    extends Premium still granted, already applied is a no-op.
  - Synced from RevenueCat (Forge v0.112.0): after each event the webhook
    reads the customer through the API (secret `REVENUECAT_API_KEY`) and
    rewrites `entitlements/{uid}` from it, every subscription and
    promotional grant included, whatever the payload says or the order
    events arrive in; a promotional grant ending no longer ends a store
    subscription's record. A customer with no Premium and no record writes
    nothing (reason `no-premium`), so such a guest stays one the cleanup
    deletes. The rules above apply only when RevenueCat cannot be read; a
    TRANSFER then fails and is retried.
- **Paywall terms and fit**: the terms under the button are one or two
  short sentences (price, period, trial length, auto-renew, where to
  cancel); the lifetime plan says it does not renew. With the compact
  benefit rows both plans sit above the pinned footer on a 393×852 phone
  (59/34 insets) in all three layouts, without scrolling; it needs the
  forge_ui change that tightens them (pin bump after it merges).
- **Paywall moments**: besides `requirePremium` and Profile's card, the app
  offers the paywall at two moments.
  - `onboarding`, once per user: when the program suggestion is left, any
    way (Continue with this plan, See other programs, nothing to suggest),
    after the tour and the permission steps. Marked shown at
    once in `settings.seenTips` (`onboardingPaywall`), so it follows the
    account across devices and reinstalls.
  - `workoutDone`: when the summary of every third workout from the first
    (finished count 1, 4, 7 …) is left by Done, back or Open programs, not
    Edit; paywall shows first, then the summary goes. Unknown count
    (offline) never shows it, except for a `firstEver` workout: its
    exercises had no stats and no stored workout is found (server, else
    cache; unreadable is not first).
  - A moment shows only to a user known free whose settings have loaded;
    Premium or unknown skips it unmarked.
- **Hard paywall from the store setup**: the current offering's metadata
  `dismissible` false (JSON bool or string "false") makes the onboarding
  moment's and the `appOpen` paywall unclosable (no close, back or sheet
  drag) until purchase or restore; absent or anything else is closable.
  While plans load it has no close; a failed load is closable, so nobody is
  trapped. Every other paywall is always closable. Debug fake store: "Offering
  dismissible" row. Which installs get it is RevenueCat targeting (dashboard),
  not the app.
- **Hard paywall for paid traffic** (Apple Search Ads):
  - Once per install the AdServices token (iOS 14.3+, no consent/ATT) is
    sent from the device to Apple's attribution API (not ready: three
    attempts 5 s apart). Apple's final answer (campaign id, or not
    attributed; no token = not attributed) is kept on the device; with no
    final answer (offline, Apple down) it is retried on later launches only
    while the signed-in user is not past onboarding.
  - After the RevenueCat user is identified (once per uid and launch), if
    attributed: custom attributes `ad_network` = `apple_search_ads`,
    `ad_campaign_id` = campaign id, and the offering is reloaded, so the
    targeting rule serves offering `hard` (`default`'s packages and
    products, metadata `{"dismissible": false}`). An offering load waits up
    to 5 s for an attribution in progress; slower, failed, not attributed,
    Android and the fake keep the soft offering. Not attributed never clears
    the attributes.
  - RevenueCat's own collection
    (`enableAdServicesAttributionTokenCollection`) is also on, for its
    charts only: it answers within 24 h, too late for this paywall.
  - Which campaigns are hard = the rule's campaign id list, changed in the
    dashboard without an app update. A developer-mode device gets Apple's
    test record, campaign 1234567890.
  - RevenueCat setup done: offering `hard` (ofrng478c2e07b1) with
    `$rc_annual` (pkge2616eb39e1) and `$rc_monthly` (pkge1e366b665a), each
    with `default`'s App Store and Test Store products; `default` still
    current.
  - Left for the dashboard (RevenueCat, project GetWorkout): (1)
    Integrations › Apple AdServices › Add Apple Search Ads integration
    (Basic; Advanced only with an Apple Ads account, via Sign in with
    Apple), for charts. (2) Once a build has set the attributes for one
    customer (a developer-mode device sets campaign 1234567890), Targeting ›
    New rule "Apple Search Ads → hard": Audience source Custom filters,
    `ad_network` is `apple_search_ads` AND `ad_campaign_id` is any of <the
    hard campaign ids>, Offering `hard`, all placements; save Live (Default
    Offering stays `default`). Testing: add 1234567890 to a rule limited to
    a TestFlight app version, check on a developer-mode device, then remove
    it. Apple Ads ad groups must not use age or gender targeting (Apple
    returns no attribution for them).
  - App Store privacy (before release, with the labels in Open questions):
    App Privacy has Usage Data › Advertising Data, linked to the user,
    purposes Analytics and Product Personalization, not tracking; no ATT prompt,
    no `NSUserTrackingUsageDescription`, privacy manifest unchanged
    (AdServices is not a required-reason API). Privacy policy should say
    Apple Search Ads installs are recognised to choose the subscription
    offer.
- **Hard paywall on every app open**: since the onboarding moment is marked
  before it opens, killing the app on it must not let a hard-offering user
  in free. Moment `appOpen` (never marked in `seenTips`; metadata decides
  closing) opens when due: each launch, each return from background, each
  time the entitlement turns inactive, and each time this paywall is gone
  without Premium (a `go` from a notification tap, a redirect, a failed load
  that let it close). A due open waits until every open page is past the
  start (onboarding and its paywall, verification, splash), the app gate
  shows nothing, no account deletion runs and no other paywall is open.
  Premium ends it; unknown waits; a free user's offering loads once: soft or
  failed ends it until the next due open, hard opens the paywall. A pending
  purchase keeps it open until approved and is not remembered across a
  relaunch.
- **Paywall** (`/paywall`, full screen): prices and trial come from the
  store (see Store set-up; the fake store uses the same numbers). Yearly
  listed first whatever the store order, and preselected; a trial shows only
  when the plan carries one; restore and legal links
  (`lib/app/legal_links.dart`) always visible. Three plan layouts for the
  A/B/C test, rest shared: A rows, B side-by-side cards (the default), C one
  plan (yearly)
  with a way to monthly. A pending purchase shows a waiting card whose
  dismissal closes the paywall (Premium unlocks itself on approval); on an
  unclosable paywall the card has no dismissal and the paywall stays until
  approval. A successful restore closes the paywall; the result shows in a
  snackbar.
- **Trial timeline**: while the selected plan has a trial (no win-back),
  every paywall shows it as one strip under the plans: today
  (full access), two days before the end "we remind you" (only while the
  app may notify and the trial is longer than that; a dot on the strip's
  line, read by screen readers), and the day the price is charged with
  the price per period. Dates are short, with the year
  only when it is not this year's. Its button names the trial ("Start
  7-day free trial") and never a price, and a paid intro or win-back
  discount's button reads "Subscribe": App Review rejected "Try for $0"
  under 3.1.2(c), which wants the billed amount to be the paywall's most
  conspicuous price (2026-12-15).
- **Trial reminder**: a purchase starting a trial schedules one local
  notification two days before the trial ends at 10:00 (none without
  notification permission or for a trial of two days or less), in the
  settings' language. It is cancelled once Premium is known not to be in a
  trial (bought, ended, never started).
- **Win-back offer**: a lapsed subscriber the App Store offers a win-back
  (iOS 18+, Apple decides) sees the free month on every plan carrying one,
  replacing any trial or intro offer (`Plan.winBack`, set only when
  eligible); buying applies it. Others and Android see the paywall
  unchanged. Fake store offers it once the subscription ended ("End
  subscription now (win-back)" row).
  - App Store Connect (2026-12-14, live two days later): `winback_1m_free`
    (monthly) and `winback_1m_free_yearly` (yearly), 1 month free in all
    175 territories, eligibility paid ≥1 month and lapsed 1-12 months, no
    wait between offers, priority high, not promoted on the App Store. The
    API refuses one before the subscription is approved and one starting
    sooner than two days ahead.
- **Manage subscription**: RevenueCat's Customer Center (`customerCenter:
  true` since 2026-12-14), set up in its dashboard: the app's accent in
  light and dark, and the cancel path's feedback survey offering
  "Cancellation Retention Discount", the "1 month free" promotional offer
  of each plan (`retention_1m_free`, `retention_1m_free_yearly`). A claimed
  month or change arrives via the entitlement stream; where it cannot show
  (fake store, error) and on Android the store's manage page opens; if that
  fails, a snackbar.
  - Cancelling from the App Store's own subscription page shows Apple's
    retention message "Cancel: 1 month free" (the owner chose both,
    2026-12-14): its header and body per locale are
    `store/app_store_retention_message.txt`, no image; each plan offers its
    retention offer `cancel_sheet_1m_free_monthly` /
    `cancel_sheet_1m_free_yearly` (1 month free, paid ≥1 month, 12 months
    between offers, 175 territories). Created on the App Store Connect
    website; sent to App Review 2026-12-14.
- **Paywall A/B/C test** (Remote Config + A/B Testing, `forge_remote_config`):
  string `paywall_layout` = `a` (list), `b` (cards), `c` (one plan); default
  `b`, empty or unknown = B (Forge's `paywallLayoutDefault`). Every arm
  shows plans, price and button without scrolling on a 402x874 phone.
  Fetched against the build's project, at most
  every 12 h in release, every minute otherwise. Startup activates the
  previous launch's fetch and fetches in the background, so the layout is
  stable per session, a new install sees B first session and its arm from
  the second, and a failure leaves defaults. Debug fake store: "Paywall
  layout" row.
  - Events: `paywall_view` {`layout`} once per paywall open, when plans
    first show to a non-Premium user (activation); `paywall_purchase`
    {`plan`: `monthly`|`yearly`, `layout`} per purchase or trial start that
    granted Premium on the paywall (goal); a later-approved pending purchase
    and a restore are not counted. Events follow analytics consent (prod:
    release builds, users who did not turn "Share usage data" off). Remote
    Config is fetched for every user regardless: an opted-out user gets a
    layout but is never measured, and the privacy policy says so. Parameter
    and experiment are set up in the console.
- **Paywall benefits A/B test**: string `paywall_benefits` = `rows`
  (default; empty or unknown = rows) or `table`, fetched and kept per
  session like `paywall_layout`, crossed with it; both events carry
  {`benefits`}. Debug fake store: "Paywall benefits" row; the admin panel's
  App settings lists it under Paywall.
  - Rows: strength, smart progression, recovery, each a small picture and
    a title (no detail line). The row answering
    the onboarding obstacle comes first and is tagged "You said: …"
    (`benefitOrder`: progress or motivation strength, don't know what or
    form progression, time recovery); without an obstacle (any paywall
    after a restart) that order, untagged.
  - Table: Free against Premium in four short rows (logging both; every
    ready-made program, charts beyond 2 weeks, recovery map Premium only),
    so its prices also show on the first screen.
- **Store set-up**. App Store: group "GetWorkout Premium" with
  `getworkout.premium.monthly` (7.99 USD) and `getworkout.premium.yearly`
  (39.99 USD, 7-day free trial), 175 territories, equalized prices; Paid
  Apps agreement active. Promotional offers "1 month free" for the Customer
  Center's cancel path: `retention_1m_free` (monthly),
  `retention_1m_free_yearly` (yearly). RevenueCat: iOS app with the In-App
  Purchase key, entitlement `premium`, offering `default` ($rc_monthly,
  $rc_annual, metadata `dismissible: true`). Webhooks: sandbox → dev,
  sandbox and production → prod (TestFlight and App Review buy in the
  sandbox with prod builds; each project skips unknown uids), each with its
  own `REVENUECAT_WEBHOOK_AUTHORIZATION`. TestFlight internal group "Team".
  Billing grace period 16 days for all renewals, sandbox too (2026-12-14).
  The owner's picks (2026-12-14): Family Sharing off (Apple cannot turn it
  off again), no "Monthly with a 12-Month Commitment" plan, multiseat
  purchases allowed (Apple's default); no App Preview video, no in-app
  event and no offer codes for now. App Store Small Business Program
  (15% commission) since 2026-12-12, entered as the start date of
  RevenueCat's iOS app so its revenue counts 15%.
  Google Play: the same product ids, each with one base plan (`monthly`
  P1M, `yearly` P1Y, 7-day grace period), prices converted from USD by Play
  for 174 regions, and on `yearly` the offer `free-trial` (7 days, users who
  never subscribed in the app). RevenueCat's Play Store app has them as
  `<product>:<base plan>` on `premium`, `$rc_monthly` and `$rc_annual`; it
  holds the service account's key, and Play's real-time developer
  notifications reach it through the Pub/Sub topic
  `Play-Store-Notifications` on `getworkout-prod`.
  Purchase, renewal, restore to a new guest, cancellation and expiration are
  verified on prod via TestFlight.
- **App Store listing** (screenshot canvas
  `design/canvas/app-store-screenshots/`): name "GetWorkout: Gym &
  Fitness Log", subtitle "Workout tracker & programs", keywords
  "fitness,workout,exercise,lifting,training,bodybuilding,muscle,body,plan,
  strength,weight,planner,log", description led by exercises and programs,
  its Free and Premium lists following Feature notes › Premium scope;
  Health & Fitness, Lifestyle; age 13+; copyright "2026 Yiğit Çuhadar".
  Seven 1320x2868 screenshots (Exercises model, Workout logger, Programs,
  Weekly volume, Body, Today, Strength) from the dev app over
  `tool/seed_demo.dart` data; the paywall capture is both subscriptions'
  review screenshot. App Privacy: 16 types, all linked, none tracking;
  custom EULA = the Terms; review notes: guest sign-in, every Premium
  entry point, and the store review account of LOCAL.md as an optional way
  to see Premium; subscriptions' description "Programs, full progress,
  plates and calculators"; App Store Server Notifications (V2, production
  and sandbox) go to RevenueCat.
  1.0.0 is sold in US, UK, Canada, Australia, New Zealand and Ireland
  (Ireland sells nothing before the trader status) until the countries of
  Decisions › Countries are entered; iPhone only: availability on Apple
  silicon Macs and Vision Pro is off (2026-12-14). The next
  version's listing is `store/app_store_en.txt` (name "GetWorkout:
  Fitness & Gym Plan") with the screenshots of
  `design/canvas/store-screenshots-next.html`; the fifteen languages added
  2026-12-12 show the English screenshots (the owner's pick, 2026-12-14).
  iPhone Duo: five 2853x2007 English screenshots of the unfolded screen
  (`design/canvas/store-screenshots-duo.html`), for the next version
  (Open › Waits outside › iPhone Duo screenshots).
  Accessibility labels (iPhone, published 2026-12-14): Dark Interface only,
  the one feature checked across the app (Open › An agent can do now,
  large text). Featuring nomination "GetWorkout 1.1: a fitting program, in
  24 languages" (app enhancements, iPhone, publishing three days after it)
  sent 2026-12-14.
  Creative assets (iOS 27's App Store), from `tool/store/creative.py` into
  `store/creative/`, without text so one set serves every language: the
  product page header (`header.png`, 3840x1646) and the search results
  image (`search.png`, 3840x2560), the screenshots' 3D figures on the
  slate background inside Apple's art safe area; uploaded to the Asset
  Library 2026-12-14. Both subscriptions are promoted on the product page,
  yearly first (promoted purchases created 2026-12-14, visible to all),
  with `promo_yearly.png` and `promo_monthly.png` (1024x1024) as their
  images; RevenueCat completes a purchase started there.
- **App Store submission**: 1.0.0 with both subscriptions, manual release;
  free, content rights "no third-party content", regulated medical device
  "No". The medical device declaration and attaching an app's first
  subscriptions to a version exist only on the App Store Connect website,
  not the API.

### Premium scope

Decided 2026-12-01 for Group 16; looks in
`design/canvas/premium-and-ideas.html` (rows named in brackets). All built.

- **Lock looks**: the plate breakdown's lock is a plain row, "Plates per
  side" with a lock and Premium (P2 C). Every other locked content is the
  user's real content blurred, with a line saying what it is and Get
  Premium (P2 B). A tap opens the paywall. Locks follow the premium gate:
  unknown never locks. What a locked thing is stays readable: a card's or
  chart's title sits outside the blur, and every blur uses the one standard
  overlay (LockedContent's title, detail and Get Premium button); a chart
  blurs only its plot (`plotWrapper`), its figure left out while locked
  (L1, L2); muscle rows keep their one blur (L3 B).
- **Charts**: Strength and Body ranges beyond 2 weeks are locked; picking
  one shows that range's chart locked (P6 A); the picked segment drops its
  lock icon so its label fits. Cardio's 12-week chart and the Steps page's
  30 days stay free (P5), as do records and every history list (Strength's
  sessions follow the picked range for everyone). Body series other than
  weight and body fat show the Premium tag and open the paywall; a lapsed
  user's locked choice is not drawn, and toggling while free drops it.
- **Sets per muscle**: wherever they are listed (Weekly volume, a program's
  weekly sets, the muscle sheet) the three most trained muscles are open,
  the rest locked (P7 A), counted over every muscle (a program card shows
  its major muscles, locking those outside the open three); a locked
  muscle's sheet hides its sets and exercises. Fewer than four trained
  muscles lock nothing. The 12-week trend, on the page and in the muscle
  sheet, is locked. The model, the week switch and the Progress card stay
  free. Bars are two-toned: main sets dark, half the assisting sets light,
  so the length is still the counted total (I7 A); the row says "7 sets ·
  3 main + 8 assisting (½)" and a Main / "Assisting, counted half" key sits
  under the list, so the figures add up for the reader. The
  Progress card keeps single bars.
- **Program limit**: every saved program counts (own, ready-made copy,
  saved from a workout, duplicate; P3 A). At 3, creating, starting a
  ready-made program not yet copied, Duplicate and Save as program open
  the paywall (`programLimited` in `programs/domain/program_limit.dart`).
  A free user's New program row says "{n} of 3 programs". A user over 3
  (Premium lapsed) keeps and trains them all, sees a notice, and adds none
  until under 3 (P4 A). Rules cannot count, so the app checks, counting
  Firestore's cache, as for custom exercises.
- **Compare**: against the previous measurement day is free (P8 A). First
  stays selectable and shows the whole comparison (values, photos, target)
  locked; Other date opens the paywall at once. The measurement summary's
  picker does the same; its default comparison with the previous day stays
  free. While locked, the picker sits above the comparison so it stays
  outside the blur.
- **Plates in the workout** (Premium): for barbell, EZ and trap bar
  exercises a one-side bar strip with "per side" and the plates sits under
  the set panel's values (P1 A); its arrow collapses it to a "Plates" row
  (P1b B), kept in settings so it follows the account; Bar and plates has
  a "Plates in the workout" switch that hides it, the free placeholder
  too. A tap opens a plates sheet for that weight; below the bar it says
  so; when the plates cannot make it, the closest. Unknown shows neither.
- **Calculators**: one page gate over the hub and every calculator
  (Today's row only navigates and keeps its Premium tag): a free user gets
  the paywall over the page and goes to Today unless they bought or the
  page is no longer current.
- **Warm-ups**: Advanced (stored code `custom`) shows the Premium tag at the
  row's end; a lapsed user keeps their Advanced warm-ups and sees their
  sets blurred under a sharp "Advanced sets" title, "Editing your sets is
  Premium" (W1). The page is one grouped card of the five schemes (name,
  then what it adds), a preview of the chosen preset and, for Advanced, a
  row per set with percent and reps steppers.
- **Strength card**: "Automatic" (default) picks, among exercises with an
  e1RM trained in the last 8 weeks, the catalogue's most popular (F3 A);
  none in 8 weeks → the most recently trained. A chip in the card's title
  row opens the list to pick another (`settings.strengthCardExerciseId`,
  absent = automatic); a pick not trained in 8 weeks shows Automatic until
  trained again.
- **Smart progression** (Premium): `settings` Progression Off / Suggest
  (default) / Auto-fill, a described sheet like Effort (D3). Suggest shows
  today's target, why, and a step chip; Use fills the undone working sets;
  Auto-fill fills them and the card offers Undo. Rules, per exercise,
  from its last workout's working sets: every set at the top of the rep
  range and no Max or Failed effort → one step up, reps back to the
  range's bottom; not at the top → same weight, one more rep on sets below
  the top; two workouts in a row below the range or Failed → same; a
  third → 10 % less, rounded to the step, never below one step: a weight
  the step cannot lighten holds instead, so a target is never no weight at
  all. Timed sets add 5 s, bodyweight
  reps one rep; no range → last time's reps are the target. Step, first
  found: the user's pick for that exercise (the chip's sheet, stored per
  exercise in Firestore, I3 A), the smallest weight change in the user's
  own log of that exercise (on the 0.25 kg or half-pound grid), its
  `incrementKg`, its equipment's default (kg: bars, Smith, cable 2.5,
  dumbbell 2, machine 5, kettlebell 4; lb: 5, machine 10). Picks live in
  `users/{uid}.progressionSteps.<exerciseId>` (kg), next to `settings`; a
  stats history point carries `failed` when a working set was Failed, so
  earlier workouts count as misses; a run counts only at the same weight.
  Use, Not today, Undo and the free card's ✕ are kept in the local workout
  file. Unknown Premium behaves as Premium. Free users: where a target would be ready, a "Today's target is ready"
  Premium card; ✕ hides it on every exercise for the rest of that
  workout, it returns in the next (I4b A). The old free hint goes.
- **Recovery map** (Premium): a Today card with the front and back model
  coloured ready, recovering or tired (N1 A); a tap opens Today ›
  Recovery (`/today/recovery`): the rotatable model with Front / Back and
  the key, then every muscle by state with its ready-in; a tap on a muscle
  opens nothing. Each working set adds
  fatigue 1 to each main and 0.5 to each assisting muscle, ×1.2 at Max or
  Failed and ×0.7 at Easy; large muscles (chest, lats, quads, hamstrings,
  glutes) recover in 72 h, the rest in 48 h; tired at 4 or more,
  recovering at 1 or more, ready below. A finished workout's sets count
  at its end, the workout in progress at now. Free users see the models
  blurred behind the lock, the key and a line naming no muscle on the card,
  and the model alone on the page (no list); the card opens the page for
  everyone. Unknown shows the title only. Lives in `lib/features/recovery/`.
- **Timed sets** (free): duration types get a stopwatch in the set panel
  after a 3 s lead-in, with Pause and Stop; Stop writes the time and logs
  the set, then rest starts; goal and last time stay in the set's head.
  Unilateral: right, 5 s switch, left. The Live Activity shows it counting
  with Pause and Stop (iOS 17+, as the rest buttons); a press applies at
  its press time (Forge `LiveActivityPress.at`), even when the app handles
  it later. Android's notification shows the time without buttons (I5 B,
  I6 A, D4). Unilateral logs the shorter side. Stop before a second is
  counted logs nothing: it ends a stopwatch with no side measured yet, and
  is ignored in the switch, so a second press cannot throw the right side
  away. The goal signals once per
  side, never for a goal passed while hidden. The stopwatch is kept in
  the local workout file, capped at the set's duration limit, and ends when
  its exercise is swapped or moved.
- **Exercise thumbnails** (free): `tool/thumbnails/render_thumbnails_test.dart`
  renders every approved recipe on both bodies into
  `assets/exercise_thumbnails/` (workflow/animations.md says when); the
  row shows the profile body's file, the dumbbell square without one.
- **Rest Live Activity** (built): the next set on the left, the countdown large on
  the right, the bar and −15 s / +15 s / Skip under, so the card stays
  under iOS's 160 pt (it was ~204 pt and was cut at top and bottom; F1 B).

### Account and privacy

- **Account page**: Data row reads backed up when the server takes pending
  writes within 2 s (so a normal write never flashes "Waiting to sync"); no
  time is recorded. Subscription row: paywall when free, Manage subscription
  for a subscription, nothing while checking or for lifetime Premium. A
  failed sign-out offers Retry, which signs out without asking again. A
  guest gets the guest card (create an account, or sign in to an existing
  one), the subscription row and "Delete my data".
- **Analytics consent** (`forge_account`, wired in `lib/features/account`):
  `settings.analyticsConsent` per user, guests included (linking keeps it;
  signing in to an existing account takes that account's answer). Never per
  device; opt-out: false off, true and null (never answered) collect. Never
  asked: no consent page; the "Share usage data" switch (Profile → Privacy)
  saves explicit true/false; the settings feature never writes the field.
  - Analytics and Crashlytics collect in prod release builds and, for
    DebugView, in debug/profile into dev, for the signed-in user with uid as
    user id; never advertising ID, Android ID or IDFV, no ad
    personalisation signals (`AD_ID` permission removed).
  - Collection starts off natively (Info.plist, AndroidManifest.xml): a
    fresh install collects nothing until the signed-in user's answer is
    known; later launches start from that user's last answer on this
    device. When the signed-in user changes or is unknown, collection is
    off until their stored answer is read, and stays off if the read fails.
    A missing answer is yes only from the server: a cached copy without one
    may predate a no from another device.
  - Turning it on first deletes crash reports recorded before. A deletion
    underway does not follow consent, so the deleted document (read as no
    answer) never turns collection back on.
- **Privacy policy link**: Profile → Privacy, in the browser.
  `LegalLinks.privacyUrl` (`lib/app/legal_links.dart`) is the only place the
  address is written; the Android build reads that line into
  `R.string.privacy_policy_url` for Health Connect's `PrivacyPolicyActivity`.
- **Legal pages**: `legal/` has privacy, terms, `kvkk.html` (Turkish KVKK
  notice), `support.html`, live on prod at `/privacy`, `/terms`, `/kvkk`,
  `/support` (see Hosting). The app links only the policy, which links the
  KVKK notice. Not reviewed by a lawyer. Decided:
  - body data rests on performance of the contract, no consent step;
  - controller is the owner by name and full address;
  - Analytics retention stated as 14 months; account deletion leaves
    analytics and crash data until expiry (14 months; Crashlytics 90 days),
    the RevenueCat record, `revenueEvents` without the uid and support email
    threads, and the policy says so;
  - Gmail (getworkout.support@gmail.com) named as a processor;
  - Firebase advertising-ID code stays linked; the policy says no
    advertising identifier is used for tracking;
  - no KVKK standard contracts: transfers abroad (Google/Firebase,
    RevenueCat, Apple) are listed;
  - Terms are the custom EULA with Apple's minimum terms; no VERBİS
    mention; contact getworkout.support@gmail.com, minimum age 13 (or the
    local age of digital consent), Turkish law and Istanbul courts.
  - `ios/Runner/PrivacyInfo.xcprivacy` declares UserDefaults CA92.1, no
    tracking and the App Privacy answers' sixteen collected types.
- **Deleting an account**: Account → "Delete account" ("Delete my data" for a
  guest) opens a page saying what is deleted, then a confirmation dialog. A
  store subscription is not cancelled. Steps:
  - The router holds everyone in place, so the vanished profile cannot open
    onboarding and rewrite the user's document; the workout in progress
    stops keeping and syncing; pending writes are sent (10 s max; offline
    fails with nothing asked or deleted); callable `deleteAccount` deletes.
  - An account with a credential needs a sign-in from the last 5 min, else
    the app asks for a renewed sign-in (password, or a button per linked
    provider) and retries; a guest skips that check. After a provider
    confirms, deletion goes on with no second tap; picking another account
    in the provider's sheet brings the dialog back saying it is a different
    account.
  - Apple linked: always Apple first; the app re-signs in with Apple and
    passes the fresh authorization code, with which `deleteAccount` revokes
    the app's Apple tokens before deleting anything (App Store 5.1.1(v)),
    using the `APPLE_SIGN_IN_KEY` secret (set per Firebase project before
    deploying `deleteAccount`), not Firebase's own revocation, which fails
    with `invalid-credential` on a device. A closed sheet, failed Apple
    sign-in or refused revocation deletes nothing. Apple-path failures never
    show the password error: offline and a different Apple account keep
    their own messages, password-looking codes (`invalid-credential`,
    `wrong-password`) and anything else show the delete failure, a closed
    Apple sheet says nothing.
  - After the server deleted the data, still signed in (so nothing of the
    next guest is touched), the app removes the user's kept workouts file,
    cancels every scheduled notification, records no consent for them,
    resets the analytics id and unsent crash reports, and marks Firestore's
    offline copy to be cleared at next start; then signs out and a new guest
    starts at onboarding. A local leftover is logged, not reported.
  - If only the sign-in is left (the function's `details.reason`) the user
    stays held on the page, which offers only a retry. A function not
    deployed or not callable shows as not available yet, never as done;
    any other failure before the data went gives the workout back.
- **Email verification** (blocking; `forge_auth`'s `EmailVerificationPage`,
  `/verify-email`): only email+password accounts must verify; Google or
  Apple next to it counts as verified; guests unchanged. Creating or linking
  an email account mails the link at once (a failed send still signs up;
  Resend covers it). Until verified the router shows the page instead of the
  app, at start too (existing unverified users included) and after signing
  in to an unverified account; once verified it goes on like the splash gate
  (Today, or onboarding).
  - No "I've verified" button: the page reloads the user every 4 s while
    visible, stops while hidden, reloads at once when shown again. Resend
    counts down 60 s from the last link this session sent, or after
    `too-many-requests`; a page opened in a later session can send at once.
  - Changing the address uses Firebase's verify-before-update-email on the
    same account (same uid and data); the page then waits for the new
    address and Resend targets it. `email-already-in-use` may go unreported
    with email enumeration protection on; the link then fails when opened.
    `requires-recent-login` is first answered by re-signing in with this
    session's password (memory only, dropped on sign-out or deletion);
    without it the user is asked to sign in again. Signing out from there
    starts a new guest on onboarding and deletes nothing.
  - Confirming an email change revokes the session and Firebase signs the
    user out; with this session's password the guest start signs in to the
    new address instead of a new guest. Without it (app restarted) the user
    lands as a new guest on onboarding and signs in with the new address;
    data stays on the account. Not checked on a device yet.
  - Email templates are Firebase's defaults in both projects (sender
    `noreply@<project>.firebaseapp.com`, link handled at
    `https://<project>.firebaseapp.com/__/auth/action`, locale en).
    Customisable later in the console (Authentication > Templates): sender
    name, subject and text, action URL (a custom domain on Hosting), custom
    sender domain.
- **Hosting**: legal pages are hosting target `legal` on prod
  (https://getworkout-prod.web.app/privacy etc.; `firebase deploy --only
  hosting:legal --project getworkout-prod`). Admin panel is target `admin`:
  getworkout-dev.web.app on dev, site getworkout-admin.web.app on prod,
  deployed with `tool/deploy_admin.sh <dev|prod>`.
- **Google sign-in set-up**: Android's Credential Manager needs the signing
  certificate's SHA on the Firebase Android app; the debug keystore's SHA-1
  and SHA-256 are registered on dev, the Play app signing SHA-1 and SHA-256
  and the upload key's SHA-1 on prod. Play's signing certificate is read
  from a split APK of the API's `generatedApks`.
- **App Check**: monitoring only; enforcement after release. App Attest is
  registered for the iOS app on dev and prod; nothing enforced. The iOS
  target is 15.0, so forge_firebase's DeviceCheck fallback (below iOS 14)
  never runs and needs no DeviceCheck key. Storage and
  the app's callables get enforced once metrics show nearly every request
  verified; Firestore, `sendAnnouncement` and the other admin callables wait
  until the admin web build (which does not activate App Check) gets a
  reCAPTCHA Enterprise provider. `revenueCatWebhook` is HTTP and stays as
  is. A debug build prints its token in the native log; add it under App
  Check › Apps › Manage debug tokens on dev (one per install). Enforcing is
  per product (API `services/<service>` `enforcementMode: ENFORCED`).

### App shell, settings and onboarding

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

### Exercises and content

- **Exercise sync**: clients read `exercises` of every status (so
  retirement or return to draft reaches the incremental `updatedAt` sync)
  and filter to `live` on device. A cache whose document count differs from
  the server's `count()` is rebuilt with a full fetch.
- **Content ownership**: Firestore is the source of truth once seeded;
  `content/*.json` is the seed and bulk-edit path. The admin panel edits
  Firestore directly and leaves `contentHash` alone, so the import skips
  (and fails on) documents edited there unless `--force`.
- **Exercise coverage** (`tool/coverage_report.dart`): reports the live
  library's breakdown, gaps and text defects; exits non-zero only when the
  files do not validate. Generator rules are checked by
  `generatorRulesCheck`. Seed: 422 exercises, 419 live. Kept on purpose:
  weekly-set warnings of the arm focus, glute focus, calisthenics and
  kettlebell programs and Bodyweight Progressions' side delts and biceps
  (focus or equipment-limited programs whose summary says so); hammer
  curls' main muscles are biceps and forearm (brachioradialis is under
  forearm); pike and handstand presses list mid delt as secondary like
  every overhead press.
- **3D model**: our own Dart renderer. `body_male.glb` and
  `body_female.glb` share mesh names (36 parts, see Body model files); the
  app loads the user's sex. The exercise page shows front and back side by
  side, worked muscles coloured, fixed so the page scrolls over them; the
  Exercises tab's model stays interactive.
- **Equipment profiles**: one list (`EquipmentProfile` in
  `vocabulary.dart`) serves onboarding's quick picks and the catalogue's
  `equipmentProfile`. Bodyweight is always available and never stored.
  Profiles store only equipment codes, so changing a pick's equipment
  never touches stored data.
- **Custom exercises**: ordinary exercises wherever the catalogue is
  listed, marked "Custom". Ids are `custom_` + a Firestore auto id (never
  collide with `ex_...`; the id tells the kind). No level, pattern or
  family: level and pattern filters never match them; no alternatives or
  variations, and are no one's. They sort first, by name, in popularity
  order. A name may repeat a catalogue name. Empty equipment means
  unspecified, doable with any; bodyweight with other equipment is refused
  on Save. Deleting one removes it from favourites in the same write;
  programs show it as unavailable like a retired exercise, workouts keep
  their copy. Added to a program it rests 90 s by default. The 500 limit is
  checked by the app on create, counting Firestore's cache; rules cannot
  count.
- **Exercise list**: the Exercises tab opens on the interactive model
  under a search box. The box is an entry, not a field: it pushes the one
  list page (`/exercises/list`, declared before `:id`) above the model, so
  back returns to the model as it was. The page holds search, filters,
  sort, count, favourites and + for a custom exercise. From the box the
  search starts empty and takes focus once the route transition completes.
  A muscle on the model opens `/exercises/list?muscle=<code>` without the
  keyboard; one gesture opens one page (a muscle opens nothing while a
  page covers the model).
  - State: search, filters and sort are app-wide while the app runs (a
    user change resets them). A model-chosen muscle belongs to that visit,
    held only by the location: arriving makes it the only muscle filter and
    clears the search (other filters and sort stay); leaving (back,
    re-selecting Exercises, a `go` elsewhere) or a link to another muscle
    removes it again, unless the user already removed or changed the muscle
    filter. So the box always opens without a model-chosen muscle.
  - While the page's muscle is the only muscle filtered, the list switches
    between exercises it is a main muscle of and those that also work it,
    each with its count, search/filters/sort applying inside. Removing it
    or adding another muscle gives the plain list; one muscle picked by
    hand in the filter sheet is a plain filtered list.
  - Every exercise list is this one widget; the picker (programs,
    generator, workout, workout history) uses it with its own state and no
    sections. The picker route (`…/pick`) takes `max`, `multiple` and
    `form` (`add`, `swap`, `replace`); Add opens from the root navigator
    over the tab bar, Swap and Replace at sibling `…/swap` inside their
    tab; each place sets its list's max (40 a workout, 20 a program day).
    Creating a custom exercise from the picker opens the form above it
    (`…/pick/new?name=`); the picker chooses the new exercise once the
    catalogue holds it (5 s at most).
- **Exercise detail**: the ⋯ menu offers "Add to workout" (the workout in
  progress, else asks to start one), "Add to program", favourite and, for
  a custom exercise, Edit and Delete, the same wherever the page opens.
  Anything an exercise lacks is left out (a custom one shows model, tag,
  logging type, equipment and Note only). Similar exercises lists
  variations and alternatives; a same-family alternative is listed once,
  as a variation; a row opens that exercise in the same tab. Catalogue
  exercises have no user note: `users/{uid}.exerciseNotes` is no longer
  read or written and stays in old documents. Records and progress are on
  the strength page, opened from Progress.
- **Body model files**: the 36 parts of both `.glb` files are named by
  muscle code: `<code>_left`/`<code>_right`, the single `abdominal`, and
  the body `none`. Source 4-view drawings:
  `design/body_models/{male,female}/{front,right,back,left}.png`.

### Exercise animations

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

### Programs

- **Programs**: limits are in `Program` (`program.dart`), checked by
  `validateProgram`; lengths count UTF-16 code
  units in fields and validation. Firestore rules validate top-level
  fields only (`name`, `days` count, `origin`); the app validates days and
  items. Items whose exercise's logging type changed are fitted to the new
  type when the builder loads them, and the user is told. The builder's
  form waits (its skeleton, no Save) while an item's exercise is not known
  to exist or not — a custom one whose stream has not delivered — rather
  than drawing the item as gone.
- **Programs tab**: the active program first, with this week's days by
  date, each done, missed, next or planned. Weeks count from the start
  date, as the length does (`ProgramSchedule.week`); a program that ran its
  length shows as finished. The tab starts nothing and has no missed-day
  choices: Today's workout card starts the day and answers a missed one,
  another day than the next starts from the program page, an empty
  workout starts on Today. The entries to ready-made programs, the
  generator (locked without premium) and the builder are the same with or
  without programs. The weekly sets card is only on the program page; for
  the active program it counts each day as many times as the schedule has
  it (none for a day on no weekday) and says so, any other program each
  day once.
- **Program page**: the menu has Edit, Duplicate and Delete; the page
  starts the program, or changes its days and stops it, or shows the
  premium lock (Start locked; an active locked copy can still be stopped).
  Each day can be started from its card (premium gate for a locked copy).
  While active, the page warns when schedule and days do not match; not
  once finished. Which days are open is view state, never stored: the next
  day while active, the first day otherwise; recomputed when days change
  (an edit may move them), and the next day opens once it moves on (e.g.
  on Start). Each program id gets its own page (keyed in the router), so a
  copy opened from Duplicate never acts on the original. "Add to program"
  on an exercise without programs opens the builder: inside the Programs
  or Exercises tab it is pushed above the exercise in that tab and saving
  or leaving returns there; from a workout or the history it opens in the
  Programs tab. In the builder, + Day selects the new day and opens its
  Rename dialog; opening the builder or switching days never takes focus.
- **Training days**: Start program, Run it again, Change days and "Start
  this program" open one Training days sheet with two modes. Custom: each
  day gets its weekdays; a weekday holds one day, so picking a weekday
  another day holds moves it; Save is off while no weekday is picked.
  Simple: the user picks exactly as many weekdays as the program has days;
  Save is on only at that count, and at it an unpicked weekday does
  nothing while a picked one turns off; days go onto picked weekdays in
  the user's week order, first day on the earliest
  (`ProgramSchedule.inWeekOrder`). The sheet opens Simple when the schedule
  is exactly that (`isInWeekOrder`) or empty, else Custom. Starting
  suggests one weekday per day spread over the week, days in turn, so it
  opens Simple (except a 7-day program in a Sunday-first week, whose
  ISO-ordered suggestion opens Custom). Simple to Custom carries picks
  over in week order (too few leave the last days on no weekday); if
  nothing was picked since Simple opened, Custom returns as it was. Custom
  to Simple keeps the weekdays when each day is on exactly one
  (`hasEachDayOnce`, put in week order on Save), else starts with none.
- **Schedule**: `activeProgram.nextDate` is a `YYYY-MM-DD` string (same
  date in every time zone); `startedAt` is a device-clock timestamp
  because starting must work offline. Every training weekday does the
  fixed day `activeProgram.schedule` gives it, every week (e.g. a 2-day
  A/B program on Mon A, Tue B, Thu A, Fri B); a day may be on several
  weekdays or none. The next day (`nextDayIndex` on `nextDate`) comes
  first; finishing a day plans the first training weekday after it with
  that weekday's day, whichever day was done. A day moved to another date
  (Do it today, Move, the calendar's move) keeps its own day there,
  replacing that date's own day for that time; later weekdays do their own
  days again. Moved earlier in its week with the calendar's move, it takes
  its own date along: Thursday's A moved to Wednesday leaves Thursday a
  rest day this week (`activeProgram.movedFrom`, cleared once the next day
  is planned anew). Moved later, training weekdays in between are left
  out. A missed next day stays next until the user does it today, moves it
  to the next training weekday or skips it (the first training weekday
  from today then does its own day); meanwhile it is planned on the first
  training weekday from today and the week plan shows it once, on its
  date, as missed. Starting a program plans the first training weekday
  from today with its day (so mid-week starts are not always day 1); when
  that is today and that day was already done today (a workout of that
  program and day started today) it counts as done and the next training
  weekday comes next. Changing training days replans the next day from
  today (from tomorrow when it was planned after today, as today's day may
  be done). A schedule naming days the program no longer has maps them
  modulo the day count and the program page asks to change the training
  days. A program with a length ends that many weeks after its start date.
- **Catalogue rules** (`lib/features/programs/domain/catalogue_rules.dart`):
  every catalogue program must pass the app's `validateProgram`, and its
  session lengths are the app's `estimateDay`. On top: every exercise fits
  the program's equipment profile (via `equipment` or an alternative set)
  and is at most one level above the program; `equipment[]` is computed
  from the exercises' primary equipment; live programs are exactly 6 free
  and 23 premium. Weekly sets per major muscle are warned about outside a
  per-level band (in the file), narrower than the volume screen's 10-20
  reference, as it says what one level should prescribe. Focus and equipment-limited
  programs miss a band on purpose and say so in their summary.
- **Catalogue in the app**: clients read the whole `programs` collection,
  every status, and keep live cards on device by `order` (no composite
  index; offline from cache after the first load). A premium program's
  days are read only once the user is known to have premium; days the
  rules refuse to a premium user show as unlocking and are re-read after
  2, 4 and 8 s, then on Retry (the entitlement may not have reached the
  server); a refused free program is a failure. Days read under an earlier
  premium status are dropped, and a page updates by itself once the
  paywall grants premium. A locked premium program still lists its days.
  "Start this program" waits for the exercise library and the user's
  programs, and is blocked with a message when a day uses an exercise no
  longer in the library (copying without it would change the program).
  After the copy offer, replace confirmation and Training days sheet it
  copies into `users/{uid}/programs` (`origin: catalog`, `sourceId`,
  `premium` for a premium one) through the builder's validation, starts
  and opens the copy; an existing copy of the same `sourceId` is offered
  first. Duplicate copies the same way and opens the builder on the copy.
  An exercise opened from a ready-made program opens its alternatives and
  variations inside the Programs tab. "Only my equipment": a program fits
  when the user owns all its primary `equipment` or all of its equipment
  profile (unknown code or missing list is not owned); while their
  equipment is unknown the filter filters nothing.
- **Recommended for you** (`recommendPrograms`):
  - Equipment type (`EquipmentProfile.typeOf`): the preset equal to the
    owned equipment, else the most similar (shared over union, bodyweight
    left out, so a much bigger preset scores low too); ties to the smaller
    preset, then enum order; nothing shared or owned is bodyweight.
  - Never recommended: `equipmentProfile` not that type (more or less
    alike); level more than one step away (beginner and advanced never
    meet); days per week more than one away. An unknown answer (old
    profiles) skips its elimination and scores 0.
  - Score: goal 3 same, 1 related (build muscle ↔ get stronger, lose fat ↔
    general fitness); level 2 same, 1 one below the user's, 0 one above;
    days 2 same, 1 one off.
  - Ranked by score alone (no free/premium split), ties in catalogue
    order, at most 3.
  - The match line names only exact matches (goal, level, days) and the
    equipment whenever known.
  - Derived from profile and equipment, so any change to them changes the
    list.
  After onboarding the best recommendation is offered, premium or not;
  with none, or the catalogue offline, onboarding lands on Today, as does
  signing in from onboarding to an already onboarded account.
- **Ready-made programs page**: search by name and filters Only my
  equipment, Level, Days per week, Goal, Equipment; while equipment is
  unknown, Only my equipment opens the filters sheet, which says why. On
  every open the Equipment filter is set to the user's equipment type
  alone, replacing last visit's filters; while equipment is unknown it is
  set once known unless the user changed a filter first; never on the
  onboarding suggestion. It is a normal filter (counts among filters on,
  each value one; Clear removes it). With no search and no filter but
  that default (or none), the page shows the active copy, then Recommended
  for you (up to 3; the active program's source excluded and replaced by
  the next best; no section when empty), then the rest in catalogue order
  without repeats. A search or any other filter hides the active copy, the
  section and the count, and lists every match. A row is marked as
  fitting by `TrainingProfile.suits` (goal, level, days), or as Premium
  while locked.
- **Copies of premium programs**: marked `premium: true`, kept through
  edits and duplicates. Without premium it stays visible and readable but
  cannot be started, rescheduled or trained; an active one shows as locked
  and is not stopped, so it resumes when premium returns. While premium
  status is unknown these actions wait. `programAccess` is the one check,
  also for starting a workout from it (Today's card, calendar, a day on
  the program page): locked opens the paywall and starts only if premium
  was bought; `ActiveWorkoutCubit` refuses it too. A workout in progress
  from it can always be finished; free workouts are never gated. The gate
  is client-side only: the copy is in the user's own collection and rules
  only check `premium` is a boolean.
- **Program generator**:
  - Decisions: every rule is editable in the admin panel, with a
    simulator; the entry stays on the Programs tab, Premium only;
    onboarding keeps suggesting a ready-made program; a generated program
    is one repeating week, saved as `origin: generated`, never `premium`;
    progression stays the workout's hint.
  - Questions: goal, level, days per week (2-6) and equipment from the
    profile, then session length, focus areas (up to `focus.max`, may be
    none), areas to leave out (up to `skip.max`, may be none), sensitive
    areas (any number, may be none), equipment style, split ("Let the app
    choose" first). No leave-out question for exercises: one is swapped or
    removed on the preview. Equipment style shows only when the equipment
    has both a machine kind (machine, cable, Smith machine) and a
    free-weight kind (barbell, EZ bar, trap bar, dumbbell, kettlebell),
    else it is `any`; split shows only when more than one split fits days,
    level and goal.
  - The app (`lib/features/generator`): the entry shows for everyone,
    locked without premium. Questions load `generator/options` first;
    offline, nothing published and failure each say so, with Retry. The
    four profile answers are prefilled from profile and owned equipment; a
    changed answer counts for this program only. Session length starts at
    60 minutes when offered, else the middle option. A page that stops
    applying while on screen (options change) gives way to the nearest one
    before it.
  - Area pickers: the body model paints and picks with the options' area
    maps (`focusAreas` on focus, `skipAreas` on leave-out); a muscle tap
    picks the first area (vocabulary order) of that map holding it, a
    muscle in none does nothing. Without the maps (older options document)
    only the list is offered. A focus area cannot be left out; picking a
    left-out area as focus takes it out. Maxima: `maxFocusAreas`,
    `maxSkipAreas`.
  - Preview: calls `generateProgram` with the answers, seed 0 and the
    app's language. The first program's failures fill the page: offline;
    not premium (re-asked after 2, 4 and 8 s, as the entitlement may lag,
    then a message with Retry); no template or no exercises (back to the
    questions); no rules; anything else a failure with Retry. Regenerate
    sends the next seed and the kept items per day; a failure (after the
    same premium retries) leaves the program on screen and says so. Kept
    items are sent only as the server takes them; their target weights,
    which the server does not take, are put back on the same exercise of
    the same day. An edited item enters the program only once valid.
    Weekly sets are counted by the app; the uncovered notice shows the
    server's `uncovered`, and after any edit the `targeted` muscles no
    exercise of the week works as a main muscle. Save stores the program
    with the server's day names and `lengthWeeks` and opens it; every
    returned program logs `program_generate` (goal, days).
  - Engine (`functions/src/generator/engine.ts`, commented step by step;
    pure: same answers, rules, exercises, seed and kept items give the same
    program): picks the highest-priority template fitting days, level and
    goal (none: typed refusal `no-template`); candidates are live, doable
    with the equipment, at most one level above the user, tier not
    `never`, no marked stress area, no main muscle of a left-out area
    (those muscles get no target). A day with no candidate for any
    priority 1 slot gives its place to the template's other days in turn,
    numbered ("Upper A 2"); none left is `no-exercises`. A `fallback`
    exercise only fills a priority 1 slot; two of one family on a day only
    when nothing else fits; slots sharing a `key` take one exercise. Doses
    come from `dosing` by goal, role and logging type; sets go to the
    muscle furthest below its weekly target (1 per main, 0.5 per secondary,
    as the app counts) within caps and the session. Day time is the app's
    `estimateDay` rebuilt in TypeScript, held to the Dart one by
    `test/fixtures/estimate_vectors.json`, plus set-up time per exercise.
    A short session drops the last non-focus priority 1 slots down to
    three exercises. Focus muscles get higher target and cap, one priority
    higher, sets before priority 2, first inside a role. Grouping never
    joins two with the same first main muscle. Kept items keep exercise,
    sets and reps even past the session. A day never exceeds 20 items (the
    app's limit). The result names `uncovered` muscles; `explain` adds each
    item's slot, score parts and next best candidates.
  - Exercise data: `generatorTier` (staple, standard, fallback, never) and
    `stressAreas` on exercises, edited in the admin panel; optional in the
    content rules; unrated counts as standard.
  - Rules: one versioned document (`generator/rules`, Data model), edited
    and published from the admin panel. The validator lives only in the
    function (`functions/src/generator/rules.ts`): the content tools check
    the seed `content/generator/rules.json` through the built
    `functions/lib/generator/cli.js` (Node; a problem refuses the import).
    The import writes the seed as version 1 (rules, their version copy and
    `generator/options`, each only if absent) when the project has no
    rules; after that the panel owns them. The seed follows the panel's
    edits on prod (focus areas: `front_delt` on shoulders, `trap` on back,
    2026-11-23); dev's version 6 (2026-12-12) brought dev to the same.
  - Engine codes are in `functions/src/generator/vocabulary.ts`; a Dart
    test holds them equal to `vocabulary.dart`.
  - Seed rules, known gaps (rules version 1): 69 of the 140 standard
    answers leave a target muscle without direct work and 83 a day under
    half the session; the intermediate Upper/Lower gives glutes 21 sets,
    above the 20 band. Exercise ratings and seed rules are a first pass.
- **Program progress**: doing another day of the active program shows it
  as done but leaves the schedule. Done days are read from workouts by
  date only (no composite index).
- **Add to program**: appends the exercise with default targets to a day
  of one of the user's programs through the program's validation; a full
  day cannot be picked; without programs it offers to create one.
- **Save as program**: on a free workout's summary only (a program day's
  summary offers saving changes to the day, see Workout › Workout
  summary). The workout becomes a one-day program: working sets, the rep
  range done or longest duration, heaviest weight (least assistance) as
  target, the exercise's default rest (90 s for custom). Exercises no
  longer in the library are left out; an invalid result (over 20
  exercises) is refused.
### Workout

- **Starting a workout**: Today starts the next program day, the calendar
  a planned day, a program's page any of its days; an empty workout only
  on Today; an exercise's page adds it to the workout in progress or,
  after asking, starts one with it. With no program day to do, Today
  points to the user's own programs (Programs tab), else the ready-made
  ones. A program day waits for custom exercises to load; exercises
  really gone are left out and the user told how many. Starting while a
  workout is in progress asks: resume or discard.
- **Finishing with sets left**: the dialog names how many are unlogged;
  with more than half of them unlogged the tap was rarely meant, so Keep
  going is the filled button and Finish anyway a text one under it
  (`confirmLeads`).
- **Workout left open** ends itself: the device keeps the last tick time
  (`LocalWorkouts.lastSetAt`, never Firestore); `workoutIdleLimit` (4 h)
  after it, or after the start with no set done, the workout is stored
  ending at that last set, or thrown away with no set done. A local
  notification saying which (id 4, `workout` channel, only where
  notifications are allowed; never asks) is scheduled for that moment and
  moved with every set; finish or discard cancels it. Ending is checked
  by a timer while running, on coming to front and on next start. The
  summary of a self-ended workout opens by itself above the open pages,
  with Edit → `/today/workouts/:id/edit`.
- **Empty workout** (`Workout.isEmpty`: no exercise; a note alone does not
  count) is open but not in progress (`ActiveWorkoutState.inProgress`): no
  shell bar, not in the local file (an old kept one is dropped on load),
  no rest, never stored; starting another replaces it. Back, minimize,
  Discard and Finish end it without asking. A free workout is in progress
  from its first exercise; a program day or exercise page start is in
  progress at once; removing the last exercise makes any workout empty.
- **Workouts on the device**: one JSON file per user
  (`workouts_<uid>.json`, app support dir, version 2): the workout in
  progress (with optional rest and pick), finished workouts not yet
  confirmed, and exercises whose stats need rebuilding. Rewritten after
  every change (latest of a burst, atomic, so in-progress → finished is
  one write), read on launch. A user never gets another's. An unreadable
  file or unknown version is renamed `.unreadable-<time>`, never
  overwritten, and the user told. The workout id is made at start, so
  storing twice stores once.
- **Logging a set**: empty fields show a suggestion, which ticking takes;
  each value from the first that has it: this workout's previous done set
  of the same type and exercise, the same working set last time, the
  program target (weight, rep range bottom, duration). A warm-up only
  follows the warm-up before it. A done set edited invalid is unticked. A
  weighted/assisted bodyweight set without weight gets none added. Effort:
  see Effort scale. Set note ≤200 chars; durations typed in seconds.
  Implausible weight: a weight more than double the reference asks first
  (log it, or fix it, leaving the set unlogged). Reference: the closest
  earlier done set in this workout of the same type and exercise with a
  weight (so a working set is never held against a warm-up), else the
  same working set last time; none or 0 → no check
  (`implausibleWeightReference`). Unticking never asks.
- **Workout screen**: shared by the workout in progress and editing a
  stored/past workout; look in the studio. One card per exercise or
  superset/circuit; only the selected set's card is open; tapping another
  opens it on its first undone set, else its last. Sets are named
  everywhere by `setLabel`/`setToDo` ("of N" counts working sets). The
  exercise page opens above the workout (`/workout/exercises/:id`;
  `/progress/calendar/exercises/:id` above the edit page), so back returns
  to the workout as it was.
  - Reordering: holding an exercise header collapses all cards to one
    line; the card (a group moves as one, never split or dropped inside
    another) follows the finger; on drop cards reopen with the same
    selection. Not while edits are refused (saving, finishing). Screen
    readers get Move up / Move down.
  - Selection: until picked, the next set to do (`nextSet`, superset-aware),
    else the first exercise; ticking moves it to the next set to do; edits
    keep it on its set or exercise (`set_selection.dart`). The pick is kept
    in the local file (dropped if it no longer points into the workout),
    so every opening of the workout page continues where the user left.
  - Sets: tap selects; long-press offers its possible types (Warm-up,
    Working, Drop set) and Remove set (also screen-reader actions), same as
    the panel's "more" sheet. Adding asks the type (drop set only for
    rep-based); a warm-up goes after existing warm-ups, others at the end.
    Retyping keeps warm-ups first (`retypedSetPosition`): a new warm-up
    moves after the others, a warm-up made working becomes the first
    working set, normal/drop stay put; selection follows, and a running
    rest forgets its set, as for any move.
  - Set panel: at the bottom, at most `SetBarLayout.maxBottomShare` of the
    page, scrolling inside. Holds the selected set's values, a drop set's
    drops, the tick and the "more" sheet (type, note, removal); shows an
    invalid tick's message. Keyboard has Next (weight, reps, then drop
    values; off on the last) and Done; tapping another value moves typing
    there keeping what was typed. A running rest shows inside (see Effort
    scale).
- **Effort scale**: optional per working set; re-picking the chosen step
  clears it. Settings: Off, By feel (default), RIR, RPE.
  `settings.effortScale` = `feel`/`rir`/`rpe` (legacy `off` reads as
  feel); Off is `settings.askEffort` false, which only stops the question
  (efforts still shown and picked in the kept scale; picking a scale turns
  it on again). All stored as RIR 0-5 (`rpe = 10 - rir`): feel Easy 4,
  Moderate 2, Hard 1, Max 0; shown as Easy from 4, Moderate 2-3, Hard 1,
  Max 0. RIR offers 5+…0; RPE offers "6 or less" (stores 4; a stored 5
  shows as it), then 7-10. Every scale ends with Failed (last rep
  attempted, not completed): `toFailure` with RIR 0, no separate switch;
  `toFailure` always shows Failed. Effort is only stored and shown, in the
  chosen scale; nothing else uses it yet, and the help says so.
  The question: right after a working set without effort is ticked in the
  workout in progress, the panel asks its effort in place of the values,
  no Skip; never for warm-ups or past-workout edits. If the tick started a
  rest, it runs as a line above (time, +15 s, Skip rest). No timeout. It
  goes when a step is picked (stored on that set), a set picked or
  exercise opened, another set ticked (its question replaces it), any set
  unticked, an edit moves sets, or the workout finishes; hidden while
  edits are refused. After it, while that rest runs and a set is left,
  the panel is the rest countdown (+15 s, Skip rest, next set); the next
  set's values return when the rest ends or at once when a set is picked
  or added. Reopening the workout page drops a question whose tick
  started no rest, and an invalid tick's message; one with a rest stays.
  A selected done working set shows its effort under its values (never an
  undone one); the panel then takes its own height instead of its max
  share, scrolling only when taller than the page.
- **Automatic warm-up sets** (Settings, `/profile/warmups`):
  - Scheme (sets in `user_settings.dart`): Off, Light, Standard (default,
    also for users who never chose), Full, or Advanced (Premium; Feature
    notes › Premium scope › Warm-ups; stored as `custom`): 1-5 sets of percent (10-95) and reps (1-20),
    in entered order. A set added to Custom starts midway from the last to
    90 % (on 5 %) with half its reps. Custom first starts from the scheme
    chosen then (Standard's sets from Off) and keeps its sets while
    another scheme is chosen.
  - Which exercises: every one, or first per muscle group: an exercise gets
    warm-ups only if no earlier `weight_reps` exercise in the workout has
    the same main muscle (first of `mainMuscles`; none → its own group).
    Bodyweight/timed ones before do not count; a loaded one counts even if
    its warm-ups were deleted. Decided as the exercise enters (program day
    in day order, superset members one after another; added or swapped
    against those before); later reordering changes nothing.
  - Stored as `settings.warmups` (`scheme`, `custom` [{`percent`,
    `reps`}], `scope` `every`/`firstPerMuscle`). Legacy
    `settings.autoWarmups` is still written (false only for Off) for older
    app versions; if the two disagree an older version wrote last and wins
    (false → Off, true with Off → Standard); without `warmups`, false is
    Off, true or missing Standard. Malformed custom sets are dropped or
    clamped; Custom without sets reads as Standard.
  - When: only `weight_reps` exercises: one empty warm-up per scheme set
    before the working sets, when the exercise enters a workout in
    progress (program day started, exercise added — also to an empty
    workout or starting with one — or swapped in with no set done). A
    swapped-in exercise that may have none loses its untouched warm-ups.
    Scheme and unit are user settings: a program day waits for them (up to
    the catalogue wait); unarrived or unreadable → no warm-ups and no ramp
    suggestion. Never on a past workout, never retroactively on a setting
    change, none if the exercise already has a warm-up or the set limit
    would be passed.
  - Values: suggestions. Warm-up n follows scheme set n (past the last,
    the last; with Off, hand-added ones follow Standard): its percent of W
    for its reps, W = first working set's weight as typed, else suggested;
    rounded to the fixed 2.5 kg / 5 lb step, never below one step nor
    above W. They follow W until typed over or ticked; W unknown or 0 →
    usual warm-up rule. In progress this applies to every warm-up of a
    `weight_reps` exercise, automatic or not; past-workout edits keep the
    plain rule.
  Warm-ups never count anywhere: no stats, volume, records, "of N" or rest.
- **Progression hint**: when every working set last time reached the top
  of the program's rep range (load-for-reps exercises with a range): the
  heaviest of them one step up, step = `incrementKg` (lb rounded to 2.5,
  min 2.5), else 2.5 kg / 5 lb. A tap fills every undone working set, then
  the hint goes. A card's "last time" is the best working set: heaviest,
  then most reps.
- **1RM**: Epley; sets above 12 reps are ignored.
- **Swapping an exercise**: same logging type keeps the sets, another gets
  as many empty ones; up to eight alternatives before the whole library.
  With sets done, only undone sets move to the new exercise, placed after
  the old one, which keeps its done sets; in a group the new one takes the
  old one's place and the finished one leaves the group, just before it.
  The picker says which sets stay logged (not warm-ups). Swap leaves the
  menu once every set is done.
- **Workout limits**: name 1-100 chars, note 1000, exercise note 500, set
  note 200, 40 exercises, 30 sets each, 5 drops per set. Rules validate
  top-level fields of `workouts` and `exerciseStats` (keys, types, sizes);
  the app checks sets before storing.
- **Rest timer**: a tick starts a rest of, in order: the exercise's rest in
  this workout (exercise menu › Rest time; `WorkoutExercise.restS`, on a
  group's last exercise, only in the local file like the goal), its
  program item's `restS`, the exercise's `defaultRestS`, the user's
  default (`settings.restTimer`: `enabled` default on, `defaultS` 90 s
  within 15-600, `notify`, `alert`). 0 is none. In a group rounds count
  working sets (warm-ups belong to no round), and only the group's last
  exercise with a working set in that round starts the rest, with the
  group's last exercise's rest (as the program estimate counts); the next
  set follows the same rounds, warm-ups first. The workout's last set to
  do starts none and ends a running one (rests between exercises stay).
  Warm-ups start none and leave a running one; drop sets rest normally. A
  new tick replaces the rest; its set no longer done ends it; an edit
  moving sets keeps it running unlinked. Finish, discard and user change
  end it. Stored as an end time on the device clock in the local file, so
  it survives minimize, background and restart. An end more than 30 min
  ahead (600 s plus "+15 s" room; +15 s never passes it) is not believed:
  dropped on load, not run when the clock went back. A damaged rest is
  dropped, a bad set position forgotten; the workout is never set aside
  for it. One that ended while away ends quietly; one reaching zero in
  front is announced per `alert` and shown over for 3 s. +15 s moves the
  end; −15 s (Live Activity only) moves it earlier, ending it at ≤15 s
  left; a moved rest keeps its start so progress does not jump.
- **Rest notification**: local, id 1, on the Android channel of the chosen
  sound (`rest_chime_vibrate`, `rest_chime`, `rest_vibrate`,
  `rest_silent`; high importance). iOS: scheduled as the rest starts
  (scheduling it at hiding never fired on a phone, as iOS suspends the
  app then), hidden while in front (forge_notifications `inFront: false`),
  cancelled (also removing a delivered one) when the rest ends in front or
  changes. Android: scheduled only on hiding, cancelled on showing or rest
  end, since Android shows it over the app. A rest moved while hidden
  (Live Activity button) reschedules in place, never cancelling first, so
  a suspension cannot leave none. Android: a rest left running when the
  app is killed in front gets none. The wish is the user's
  (`settings.restTimer.notify`, written only by their answer or the
  switch); the permission is the device's, never in Firestore. On a
  device not asked yet, any workout start asks in the app first, before
  the workout opens, only while the rest timer is on; closing is Not now;
  the system is asked only after Allow. No answer yet but notifications
  already allowed → nothing asked, Start counts as Allow. Not now is
  remembered per device (marker file in app support); a device refusal
  leaves the wish, so allowing devices still notify. Allow then asks, on
  Android, for exact alarms (else it may be late).
- **Workout on the lock screen**: drawn by the system so times run without
  the app; look in the studio. Follows `ActiveWorkoutState.inProgress`:
  from the first exercise until finished/discarded or user change or
  sign-out; kept while finishing. Nothing is shown or removed until the
  workout is loaded at start; then a leftover is updated or removed. While
  `settings.restTimer` is enabled a running rest shows instead, with the
  next set, back to the workout when over, skipped or unticked. The
  workout shows the set to do now: `nextSet` after the set ticked last in
  this run (whatever became of its rest; forgotten when that set is no
  longer done); after a restart, after the kept rest's set. Silent
  whatever `notify` says: only the rest notification announces the end.
  Every return to the front shows it again, unchanged content too, so a
  swiped-away or expired Live Activity comes back. A failed show/removal
  (also iOS with Live Activities off) is logged once and the same content
  not retried until the app shows again; changed content is tried at once.
  - Android: ongoing silent notifications on channel `rest` (default
    importance, as lower may be hidden on the lock screen), one at a time:
    the workout (id 3, counting up) or the rest (id 2, counting down with a
    timeout at its end, so the system removes it even with the app
    killed). When a rest starts the workout is scheduled back for its end
    (exact if allowed, else possibly late, never a stale countdown); it has
    its own id because a notification replaced as the countdown times out
    could be removed with it. A rest cut short drops the scheduled one and
    shows the workout at once. Both ask for Live Update promotion (Android
    16, `POST_PROMOTED_NOTIFICATIONS`). A tap opens the app with payload
    `active-workout`, handled like the iOS tap. They need the notification
    permission and never ask. No foreground service (nothing must run; it
    would need a declared type and Play review), so from Android 14 the
    user can swipe them away while unlocked, until the next change. No
    buttons.
  - iOS (16.2+, nothing below): one Live Activity per workout from the
    `RestTimer` widget extension (name and bundle id historical), started
    in front through `forge_live_activity`; texts come from the app. With
    every set done but not finished it says so and points to the app;
    logging and Finish stay in the app. During a rest: −15 s, +15 s, Skip
    (iOS 17+), as `LiveActivityIntent`s in the app's process without
    opening it: the Runner moves the shown rest at once (+15 s up to 30 min
    ahead, −15 s ending it at ≤15 s left, Skip ending it) and hands the
    press to Dart, which answers only once the workout's rest and the rest
    notification are moved (≤5 s), so iOS keeps the app awake until then.
    A press before Dart listens waits in the Runner's user defaults until
    the app next listens, perhaps only when the user opens it; presses
    older than 4 h (`workoutIdleLimit`, after which a workout has ended
    itself) are dropped. A press counts at its time: Pause, Resume and Stop
    act at it however late they arrive; −15 s, +15 s and Skip only when the
    rest running at the press is the current one (not after it ended, as
    on a stale activity, nor before a rest started later in this run), and
    then on that rest as it is now. A press while stale is applied. No
    push updates (`pushType: nil`), so the app cannot change it while
    suspended: stale date = rest end, and the widget draws the rest only
    while not stale and its end is ahead. iOS does not always redraw then
    on a phone, so the rest card leads with the next set, the rest a row
    under it, and at zero already reads as that set. iOS ends an activity
    after 8 h (lock screen up to 4 h more); the next show in front (every
    return to the front) starts a new one, as after a swipe-away. A tap off the buttons opens
    `getworkout://workout` (`getworkout` scheme in `CFBundleURLTypes`); the
    Runner keeps the URL until Dart takes it, so a launching tap is not
    lost; Flutter deep linking is off (`FlutterDeepLinkingEnabled` false).
    The tap joins the notification taps' path: held until the app is past
    start and the workout loaded, then the workout page is pushed through
    the router as from the minimized bar (so the unsaved-changes guard
    sees it), unless already open or no workout in progress. No App Group
    and no `live_activities` plugin (it needs iOS 16.1 app-wide): the app
    keeps iOS 15, ActivityKit weak-linked.
  - iOS traps: content the extension cannot decode draws as an empty
    workout with no error, so a key renamed in
    `ios_workout_lock_screen.dart` must be renamed in
    `WorkoutActivityContent` too. `RestTimer` signing problems show only
    in the device log (`sudo log collect --device-udid …`); a stale
    free-team profile made iOS end each activity at once, fixed by
    deleting it and building with `xcodebuild
    -allowProvisioningUpdates`. An activity started by a build before the
    bridge moved into `forge_live_activity` is invisible to the app and
    stays until iOS ends it.
- **Finishing**: the workout, its exercises' stats and, when it did the
  active program's next day, the program advance
  (`users/{uid}.activeProgram`) are one batch (all or none; works
  offline). Advancing is decided from the programs the device knows then;
  if not loaded the program is left and the summary says so. The finished
  workout stays on the device until its batch is acknowledged (see
  Unconfirmed workouts); one refused comes back as the workout in
  progress once none is open, and the user is told, so none is lost; its
  program advance went back with the batch.
- **Workout times**: `startedAt`/`finishedAt` are device-clock, so offline
  workouts keep real times; `finishedAt` ≥ `startedAt`. A program day
  counts as done on the local date its workout started.
- **Records**: heaviest weight (every type with a weight except assisted),
  best e1RM and best set volume (`weight_reps`, `weighted_bodyweight` on
  added weight), most reps (rep types), longest duration (duration types).
  Warm-ups never count: a warm-up-only session adds no history point and
  leaves "last time" (working sets only). A drop set's volume includes its
  drops; its other records use its first part. A record must be beaten,
  not equalled; an exercise's first workout sets records but celebrates
  none (summary or page tags).
- **Workout summary**: duration, exercises, working sets, records (no kg
  volume shown; `volumeKg` still computed and kept in stats), then muscles
  worked and each exercise's done sets, a group as one block; look in the
  studio. The comparison reads the program's finished workouts by
  `programId` (no composite index), server within 2 s else cache, before
  the batch is written. A free workout offers Save as program (see
  Programs). A program day offers saving its changes to the day instead,
  only when the workout changed it: exercise added/removed/swapped, order,
  a working set count or a rest (not reps or weights), judged on the
  workout before finishing (every set) against the day's items
  (`changedProgramDay`). It asks first; then the day's next workouts use
  these exercises and sets (kept items keep targets, new ones take them
  from their sets). The offer goes once saved.
- **Stats update**: computed at finishing from the server's stats when it
  answers for all within 2 s, else the cache's (transactions do not work
  offline). Cache-based stats, and unreadable ones (left alone, not
  overwritten), are listed on the device and, once the finished workouts
  are confirmed, rebuilt from that exercise's workouts read from the
  server (`rebuildStats`, ≤500 workouts; beyond, left). This also repairs
  two devices finishing at once. History keeps the latest 1000 points,
  each with its `workoutId`. A rebuild first waits for the device's
  pending writes (offline: until online), so it never reads past an
  unseen edit. A rebuild crossed by an edit or finish of the same user
  runs again, so the last stats write always follows every change.

### History and editing

- **History**: the calendar's list (see Calendar) holds the month's
  finished workouts, read with the month (no paging); rows have no records
  mark. The workout page (look in the studio) names exercises from the
  catalogue (custom included), else by the stored name (retired/deleted);
  a missing program shows as deleted. It shows the active copy's run week
  (`ProgramSchedule.runWeek`, none before the run started), efforts on the
  chosen scale, and a record tag only on a set holding a record the
  exercise still keeps (`GetHeldRecords`: one stats read per exercise).
- **Editing workouts**: edit, delete and add-past each store the workout in
  one batch, never changing `activeProgram`; a past workout has no program
  (a program day only fills its exercises); the edit page also deletes
  (closing with the workout's page); moving a program workout's start only
  moves the day shown as done. Edits keep ticked sets only and pass
  `isStorable`; the use case also refuses a future start/end and a
  duration over 24 h. The batch carries the stats of every touched
  exercise, before and after, rebuilt with `rebuildStats`, only when the
  server returned all their workouts within 2 s after pending writes;
  never from the cache (may lack workouts). Every touched exercise then
  joins the stale-stats list and is rebuilt from the server, as after
  finishing. Over 500 workouts an exercise keeps its stats on both paths,
  so they may stay stale after an edit.
- **Past workout**: the calendar's + asks date (up to today), start time,
  duration and, with an active program, a program day whose exercises fill
  the page. No name field: named after its program day, else "Workout".
  Saving with unticked sets asks first and leaves them out.
- **Editing a workout that changes elsewhere**: the edit page follows the
  stored workout. Changed elsewhere → save blocked until reload (dropping
  edits) or discard; deleted elsewhere → only discard. A save replaces the
  latest version, never re-creates a deleted one.
- **Unconfirmed workouts**: a workout with an unconfirmed change
  (`hasPendingWrites`) can be viewed but not edited or deleted; its page
  says it waits to sync. Deleting a confirmed workout also removes it from
  the device's awaiting-confirmation list, so an in-flight confirmation
  never brings it back. Confirmation uses the batch's own answer:
  acknowledged → dropped from the device even if deleted elsewhere since;
  refused → back as the workout in progress. Only for a save from before
  an app restart (answer lost) does absence on the server count as
  refused. A refused edit or delete is undone by Firestore with its stats
  (one batch) and reported on the calendar.

### Today and progress

- **Today tab**: what to do now: the workout card, a "Start empty workout"
  row (every day; asks first while a workout is in progress) and the
  calculators card. Week strip, this week's sets and steps are Progress's.
  The app never calls the empty workout "free": users read that as "at no
  cost". The workout card shows:
  - A workout in progress (not empty): that workout with Resume, opening
    it like the bar, never starting another. Workouts store no day name,
    so its program day shows only while that day would still give its name
    (not renamed, moved or deleted). While still being looked for: title
    only, never Start.
  - An active program: the program (opens its page), next day, planned
    date, Start. Shares the Programs tab's program list cubit (one
    instance), so both show the same plan. A next day planned after today
    with none missed makes today a rest day: the rest-day card with
    "Start <day> early", or, if a workout was finished today, a done-today
    block over the next day's row; until today's workouts are known, title
    only.
  - A missed day shows Do it today / Move / Skip instead of Start, only
    while the program is open, as in Programs; Start returns once answered.
    A failed choice is reported by the prompt that made it (never both
    tabs); a later server refusal is reported once by the shell.
  - A locked premium copy shows its day locked, Start opening the paywall;
    its missed day stays the locked block. Premium status unknown → title
    only, as Programs waits, so a missed day never shows as planned.
  - No program, or finished: one way on, to the user's saved programs
    (none finished), else the ready-made ones.

  The Recovery card draws its pair at 86 % of the card's width, so the
  rows under it are on the first screen; locked, its one line is the lock
  overlay's, with none under the key.

  No quick actions besides the calculators card (calculator pages,
  including Plates' bar and plates page, are Today routes
  `/today/calculators/...`) and the rest-day card's suggestions: cardio is
  logged under Progress → Cardio, past workouts on the calendar. The
  rest-day walk reads today's steps against `settings.stepGoal` (again on
  goal change and resume) and only checks access, never asks the system.
  No loading spinner on this tab. The tab moves to the new day on resume.
- **Progress tab**: one card per area, opening its page from anywhere on
  the card; each has its own cubit and failure, so one failing leaves the
  others. Body: latest weight with change since the previous weigh-in,
  newest body fat, last 2 weeks' weights. Calendar: this week's strip (the
  app's only one); no month count. Weekly volume (the app's only this-week
  sets): this week's sets against the active program's planned weekly sets
  (each day counted as many times as its weekdays in the schedule), the
  three most trained muscles (as many as the Weekly volume page opens to a
  free user), then how many trained muscles are in, below
  and above the band; no running program → the count alone. Strength: the
  most recently trained exercise with an e1RM, its latest workout's best
  e1RM and the change since the first e1RM of the last 2 weeks (none with
  a single estimate). Opens the strength list. Cardio: this week's
  distance, sessions, minutes. Steps (the only steps card): today against
  the goal; a Steps page link while not set up; no card without a health
  store. Body and Strength cover `progressCardRange` (2 weeks) for
  everyone; longer history is on the chart pages.
- **Measurement-day prompt**: under Progress's Body card while the
  measurement reminder is on, from `measurementPromptDays` before its next
  date through that day, until a measurement day is saved in that window.
  Swiping hides it until the next date (kept on the device).
- **Calendar**: Progress → Calendar is one scrolling page, month card then
  the month's list (studio). Follows the month's dates ±6 days live:
  workouts and cardio by local start date, a range on one field (no
  composite index). One month ahead shows planned program days. The list
  holds workouts, cardio, planned days (Start) and missed ones (Do it
  today); a date is marked for each. Planned days follow the week plan's
  logic over any range. A program day done (active program's workout of
  that day on that local date) shows only as its workout; done twice on
  one date shows once, in Programs too. A next day done on its date
  without the program advancing (not loaded at finishing) counts as done,
  here and in Programs, whose missed-day prompt knows only this week's
  done days. The missed next day shows on its date as missed and again
  where planned now. Only the next day moves: to a day from today to its
  week's last day; following days follow. A planned day starts like any
  program day, so a locked premium copy's days open the paywall. A workout
  opens its page under the calendar, a cardio session its page (which
  finds only the 500 newest). Unreadable programs still leave what was
  done shown. The calendar reports workout edits the server refused.
- **Weekly volume**: per completed working set 1 for each main muscle, 0.5
  for each secondary; warm-ups do not count, a drop set is one set. Same
  counting as programs (`muscleSets` in
  `exercises/domain/muscle_volume.dart`). Muscles: the library's current
  ones (custom included), else those stored with the workout (retired or
  deleted). Every muscle is judged against a 10-20 sets/week band
  whatever the level: below, within (ends inclusive) or above. Progress →
  Weekly volume shows one week, current first; earlier weeks browsable,
  never later. A workout belongs to the week of its local start date, so
  DST never moves it. The model is painted on the heat scale topping at
  20; a muscle with no sets keeps the body colour. Tapping a muscle lists
  the exercises and workouts that gave it sets. The 12-week trend (the
  week shown and 11 before, total sets each) is read for everyone and
  shown locked to a free user (Feature notes › Premium scope › Sets per
  muscle). Changing week keeps the previous on screen until
  the next arrives, so the model keeps its camera. The Progress card uses
  the same use case with one week, never the trend.
- **Strength card figure**: the Progress card names it "Estimated 1RM"
  under the exercise line, and a change of zero reads "No change in …"
  rather than "0 kg in …". The summary's "Worked today" bars use the same
  weekly 10-20 band as every other set bar, so one workout fills little of
  the track.
- **Strength**: Progress → Strength lists exercises with stats (the whole
  `exerciseStats` collection, live), most recently trained first, searched
  by catalogue name, custom included; loading until every exercise is
  named or known gone (shown as removed, since stats keep no name). If
  that read grows too costly, the fix is a small last-trained index
  written in the same batch as the stats. An exercise's page opens from
  the list only: chart of each workout's best e1RM, records (best e1RM,
  heaviest weight, most reps, best set volume, longest time) with their
  sets, and sessions in range; an exercise never with an e1RM shows no
  chart and every session. A workout's best set: highest e1RM (then
  heavier, then more reps) for a load, least assistance (then more reps),
  most reps, longest time, or heaviest timed (then longer); a record's set
  among equal values is the heavier (heaviest weight: more reps). Ranges:
  2 weeks (default), 6 months, 1 year, all (beyond 2 weeks Premium:
  Feature notes › Premium scope › Charts); a range starts at
  local midnight of the same day that many months back, or that month's
  last day when shorter. Records are all-time.
- **Charts**: all Forge's (`Chart.line`, `Chart.bar`, `MultiSeriesChart`);
  no app chart code.
- **Cardio**: Progress → Cardio is one scrolling page (studio): this
  week's summary (distance only when a session has one), 12-week minutes
  chart, sessions per week newest first; a session opens its page with
  Edit and Delete. Weeks start on the app's first weekday everywhere. The
  list follows the 500 newest sessions, plus the last 366 days' workouts
  in Apple Health / Health Connect (`forge_health`, read on opening and
  resume, never stored; cardio kinds map to the matching type, strength
  work left out). These need the workouts permission (Android:
  READ_EXERCISE, READ_DISTANCE, READ_TOTAL_CALORIES_BURNED,
  READ_HEART_RATE); without it none are read. The Steps page's Allow
  access asks steps, then workouts. They show on Cardio, the Calendar
  (read once per user, marked and counted as cardio) and the Progress
  card, and cannot be edited or deleted here. Their tag names the store on
  iOS; on Android the saving app when its package is known (Strava, Google
  Fit, Samsung Health, Garmin Connect, Fitbit and a few more), else Health
  Connect. Pace is rounded to the nearest second.

### Body, steps and calculators

- **Weight log and measurement days** (Progress → Body): a quick log is an
  entry with only `weightKg` (today keeps the current time, another day is
  noon). A measurement day is a step flow: weight → each tracked measurement →
  front, right, left, back photos; every step skippable, the last saves,
  nothing entered saves nothing. Edit re-runs the form or flow prefilled:
  skipping keeps the stored value (a value typed there is dropped); only an
  emptied field with Next clears one; an entry's own measurements stay steps
  even if no longer tracked; a value left as shown keeps its stored metric
  value exactly. Leaving asks first when a value changed or a picture was
  taken. The flow loads previous photos itself, so it works when opened first
  (e.g. from a reminder). A tracked pair (upper arm, forearm, thigh, calf)
  shares one step with Left and Right fields, skipped/cleared per field.
  - `settings.trackedMeasurements` is stored only once the user chooses; any
    stored list counts as chosen. Default until then: chest, waist, hips, both
    upper arms and thighs, plus the body-fat measurements of the profile's sex
    once known. Edited from the flow's app bar.
  - Limits: weight 30-300 kg (as profile), measurements 10-250 cm; values are
    typed to one decimal in the user's unit, so half a shown step of slack lets
    the shown limits pass (66.1 and 661.4 lb, 3.9 in).
  - Saving or deleting an entry sets `profile.weightKg` to the most recent
    dated entry with a weight (calculators and target distance use it); with
    none it is left. A weight given elsewhere (onboarding) is logged as a quick
    weigh-in dated now, unless that day already has one.
  - Firestore rules validate `bodyEntries` (date timestamp, numeric
    `weightKg`, `measurements`/`photos` maps whose known keys hold numbers and
    strings).
- **Body page**: Overview and Compare (Measurement summary below).
  Overview's three figures: latest weigh-in, newest body fat, and their lean
  mass, each changed against the measurement day before the newest, counted
  only for values dated after it. The chart shows up to three user-picked
  series: weight, body fat, fat mass, lean mass and every measurement as
  lines; weekly sets and daily steps (week average, today's partial day left
  out) as bars; plus the target weight line while weight shows. Weight carries
  a rolling 7-day average (mean of weigh-ins in the 7 days ending on each,
  within the range). Each series has its own scale; tapping a day shows that
  date's values (a pair as the mean of its sides). Series and ranges beyond
  weight, body fat and 2 weeks are Premium (Feature notes › Premium scope ›
  Charts); ranges are Strength's, the range control shows only with entries older
  than 2 weeks. Daily steps only where the health store can be read; under
  "All" they go back to the oldest body entry or one year, whichever is older.
  The series choice is device-only (one JSON file per user in app support), so
  no data model field; a new device starts from the default (weight, plus body
  fat once an entry has one); an unreadable file counts as not chosen.
- **Body fat** (derived, never stored): US Navy, the calculators' formula,
  from an entry's measurements and the profile's sex and height. Waist is
  measured at its narrowest, abdomen at the navel, so men need `neck` +
  `abdomen`, women `neck` + `waist` + `hips`; one mapping, shared with the
  calculators' prefill, says which is the formula's waist. Missing or rejected
  values show none. One decimal, as a chart series (once some entry has one),
  in history rows, on the entry and in compare. "Measurements to track" has a
  Body fat box: ticked exactly while all its measurements are tracked (nothing
  stored); ticking ticks them, unticking unticks those outside the standard set
  (men: neck and abdomen; women: neck); if none would change it stays ticked
  and says to untick one. Without sex or height it links to profile details.
  Each measurement step shows a one-line tape-placement hint.
- **Camera orientation**: the photo camera holds the screen and capture in
  portrait. `camera_avfoundation` 0.11.1 turns the iPhone 17 family's Center
  Stage front camera 90° wrong (flutter/flutter#196204, no fix released), so
  the app overrides it with a patched copy in `third_party/camera_avfoundation`
  (pristine 0.11.1 minus `example/`; changes marked `PATCH` in
  `DefaultCamera.swift`). The patch applies fixed angles relative to the
  connection's starting rotation; `RotationCoordinator` follows physical
  orientation and cannot honour the portrait lock.
- **Measurement summary** (`/progress/body/summary/:id`): opened in place of
  the flow right after a new measurement day is saved, never after an edit.
  The same comparison is the Body page's Compare view, opened for a day from
  its page at `/progress/body?compare=<id>`. Without a link Compare shows the
  newest measurement day that has an earlier one, else the only one alone, else
  that there is none; the later day can be picked among days after the earlier.
  A measurement day is an entry with measurements or photos (not quick weight
  logs, as for reminders). Baseline: a measurement day before the entry, the
  previous by default, or the oldest or any other; the control shows only with
  two or more; a chosen day deleted or moved after the entry falls back to the
  previous. Body fat, fat mass and lean mass use each day's own weight (fat and
  lean mass need the later day's); otherwise a notice says what is missing (sex
  or height with a profile link, measurements, rejected values, the day's
  weight). Every value either day has shows before → after with the difference.
  Target (hidden without a target weight or that day's weight): an estimated
  date at the rate between the days, only when not reached (within 0.05 kg),
  the earlier day has a weight, the days are ≥ 7 days apart, the weight moved
  toward the target, and the date is within 2 years from now; else the
  distance, or reached. Photos of every pose either day has go on Forge's
  before/after slider; missing ones are fetched from backup once per screen.
  Without an earlier day: the day's values without changes, the target, and
  photos without a slider.
- **Photos**: private app storage plus Cloud Storage backup; never the gallery
  or device backups: Android's `res/xml/data_extraction_rules.xml` and
  `backup_rules.xml` exclude `files/users/` and `files/body_photo_backup.json`;
  iOS sets `isExcludedFromBackup` on the photos' folder (channel
  `getworkout/backup_exclusion` in `AppDelegate.swift`).
  - Taking: `forge_camera`'s ghost camera (previous photo of the pose at 35%
    over the preview, mirrored with a mirrored front preview); back camera
    first. Stored shrunk, upright, metadata (location) stripped, in app support
    at the storage path, the same string the entry's `photos` map holds. The
    camera's own file is removed once stored, on retake or skip, and when the
    flow is left. Paths carry a revision (`{pose}-{capture ms}.jpg`), so a
    retake is a new path and every device sees its copy is stale. A photo can
    be retaken, not removed alone.
  - Saving is one change: photos stored, then the entry written, then uploads
    queued; a failure removes what that attempt stored; a retry reuses the
    flow's entry id. Photos a retake replaced, or a deleted entry's, are
    removed (locally and queued for backup) only once the server confirms the
    write; a refused save removes its new photos instead, so an undone change
    leaves nothing.
  - Backup (background): each photo's state (upload, delete, uploaded) is in
    `body_photo_backup.json`, written one save at a time; an unreadable file is
    renamed `.unreadable-<time>` and never overwritten. Work is for whoever is
    signed in, checked before each task; failures stay queued and retry at
    start, sign-in, resume and the next queued change; a newer state for a path
    wins over a running task. Nothing uploads or fetches while signed out. Each
    entries snapshot reconciles: device photos an entry names that the queue
    does not know are queued for upload (lost queue, pre-backup photos). A
    photo missing on the device (new phone, retake elsewhere) is fetched when a
    page shows it.
  - Account deletion stops the user's backup and drops their queue before the
    `deleteAccount` callable runs, so no upload lands after the server deleted
    `users/{uid}/`; it resumes the backup if deletion did not happen, and
    removes the photos with the rest of device data. Guests are backed up like
    accounts (linking keeps the uid). A guest who is left (signed out, or
    replaced by signing in to an existing account) can never return, so their
    device photos and queue are removed then.
  - Orphans: on every sign-in, once the server has answered (a non-cache
    snapshot, unlimited so old entries count, including unsent writes), the
    user's device photos that no entry names, the queue does not know and are
    older than ten minutes are removed (saves stored but never written, or
    refused while the app was closed).
  - `storage.rules`: owner only, `image/jpeg`, under 5 MB, names
    `(front|right|left|back)-<digits>.jpg`.
- **Steps**: read-only from Apple Health / Health Connect via `forge_health`;
  never stored. Platform store in every iOS/Android build; the fake only in
  debug/profile builds on other platforms. The Steps page (Progress tab) reads
  the last 30 days in one call and derives today and the week; reloads on
  resume and pull, never polls. Access: unless granted, a one-screen
  explanation first, the system asked only after "Allow access"; that the user
  was asked is a device marker file (app support), because HealthKit never
  says. An Android refusal offers opening Health Connect and asking again; a
  missing Health Connect offers its store page. On iOS a month of zeros shows a
  hint to allow access in Settings, never a denial. A failed refresh keeps the
  steps and says so. Shows this week (default) or the last 30 days (kept only
  while open), with daily average and goal days over the chart's days before
  today (as on Body; hidden on a period's first day). Goal: `settings.stepGoal`,
  default 10,000, 1,000-50,000 in steps of 100; a typed number rounds to the
  nearest 100. Each change saves at once; the row shows and steps from the
  last pick until its write returns, so quick taps all count, and drops it when
  a save fails. Open: the steps domain imports `forge_health` whole, platform
  code included; import a domain-only library once the package exposes one.
- **Calculators start from what the app knows**: one read of profile and body
  entries on open. Sex, age (current year minus birth year) and height from
  the profile; weight from the newest dated entry with one, else the profile;
  neck, waist, abdomen and hips each from the newest entry that has it (may be
  different days: neck rarely changes, waist drives the result); body fat
  (BMI/FFMI) by US Navy from those when possible; activity from `daysPerWeek`
  (2 light, 3-5 moderate, 6 active). The body fat calculator shows the selected
  sex's waist measurement (men abdomen, women waist), none while sex is
  unknown. 1RM and the macros' calories stay empty (no single source); goal and
  target weight map onto no input. A body-log value shows its measured date
  (body fat: the oldest of its circumferences'); profile values none. Known
  values are starting values only, never written back. A late value fills only
  inputs the user has not changed; a user-saved value is theirs, even cleared.
  An unreadable source adds nothing. Inputs reject out-of-range values; reps
  take 1-100, so a set above 12 reaches its own row message.
  - Bars: units, bar and plates from settings. EZ and trap bars have their own
    weights, defaulting by unit (EZ 10 kg / 25 lb, trap 25 kg / 55 lb) until
    customised; the workout's plate breakdown uses the bar of the exercise's
    equipment (barbell, then trap, then EZ).
  - Calories: daily need is maintenance, with lose/keep/gain rows at 7,700
    kcal per kg: 0.5 and 0.25 kg a week, or 1 and 0.5 lb for pound users
    (named unrounded); a target raised to the daily minimum, or no loss below
    it, says so.

### Help, feedback and the review prompt

- **Help & feedback**: two entries: Profile › More › "Help & feedback" (source
  `profile`) and "Write to us" in the review prompt, opening the form above the
  asking page (source `rating`). Message (≤ 2000 chars) and optional reply
  email prefilled with the account's (Apple relay included; empty for a
  guest); no topic. The app adds version, device details and user id;
  unreadable device details are sent empty. Sending writes
  `users/{uid}/feedback/{id}` without waiting for the server (offline goes out
  later). The form checks what the rules check; a later rules refusal is only
  logged. No email or push of new messages; they arrive in the admin Support
  inbox. Form, use cases and the inbox's domain, data and cubits are
  forge_support's; the app passes path, sources, strings and analytics event,
  and keeps the inbox page.
- **Review prompt** (forge_review): two kinds of moment. Each workout summary
  counts once on the device (by workout id); each app open (Today at launch,
  each resume) counts the local calendar day once. First ask: the first moment
  that can ask once two workouts were counted or the app was opened on three
  different days, whichever first (the second workout's summary, or Today at
  an open on/after the third day). The user's first-ever workout summary counts
  but never asks. Later asks only at a summary with a new record ≥ 30 days
  after the last ask; never twice in one app version
  (`FeedbackModule.reviewRules`). A free user's asking summary still leaves
  through the workout paywall: ask while the summary shows, paywall on Done.
  Today asks only while in front with nothing over the tabs (paywall, workout,
  dialog, sheet); a day counted while covered asks at the next uncovered open.
  An ask is recorded when decided, so closing the app on it counts, and one
  covered between deciding and showing is spent unseen. History is in shared
  preferences (reinstall restarts it). The app's own question comes first: yes
  opens the platform prompt, which decides whether to show (iOS: ≤ 3 a year;
  never in TestFlight); no offers the feedback form.

### Notifications

- **Reminders**: `settings.reminders` holds a workout reminder (time of day)
  and a measurement reminder (every 1, 2 or 4 weeks from a first date, which
  gives its weekday); both off by default.
  - Workout: one local notification at the time on every date the schedule
    plans a day for, 28 days ahead (≤ 28 pending); none for a day done on that
    date, once the program has run its length, or for a locked premium copy.
    Only the next day is named; later ones name the program (due only if the
    user keeps to the plan).
  - Measurement: the next four occurrences except dates with a measurement day
    (quick weight logs do not count), so a measured one leaves three and ids
    stay distinct. Picking the series' own weekday or cadence changes nothing;
    another weekday restarts the series on that day's next date.
  - Horizon: planned only while the app runs, so after four weeks unopened no
    workout reminders remain and the measurement one stops after its four.
  - Replanned on every program list, settings or measurement-day change, user
    change and resume; equal pending reminders stay. While settings, programs
    or measured dates load or fail, or a premium copy's status is unknown,
    pending ones are left, so a start never drops reminders; a reminder turned
    off is always cleared; a user change or sign-out drops them at once.
  - Ids: rest 1; Android lock-screen rest countdown 2, workout in progress 3;
    workout 100-127 (by date); measurement 200-203 (by occurrence);
    announcement in front 300. Android channels: `workout` for all but the rest
    countdown (`rest`); both created at notification init on app start (no
    permission needed), so a pushed announcement finds `workout` first.
    Reminders do not ask for exact alarms on Android (may fire up to an hour
    late).
  - Taps: workout reminder opens Today (stays on the workout in progress if
    that is in front), measurement reminder a new measurement day (unless one
    is open), announcement its link, else Today. A launch tap waits until past
    splash, onboarding and email verification.
  - Permission: turning on a reminder, or the rest notification in settings,
    asks in-app first (unless already allowed), then the system; after a
    refusal the wish is stored on anyway and the app's notification settings
    are offered; declining the in-app question changes nothing. While the device
    refuses, the Reminders group starts with a notice that asks on a never-asked
    device, else opens settings. Platforms read never-asked as refused, so a
    marker file (`notifications_asked`, app support) is written by every
    request. Flow, permission state and marker are forge_notifications'; the
    app passes the text.
- **Announcements**: FCM topics `announcements_<locale>` (`announcements_en`
  in v1), followed once notifications are allowed, for the device language,
  leaving other languages'. Notification messages: the system shows them in
  background (Android channel `workout`, icon `ic_notification`); in front the
  app shows a local notification. A tap opens `data.link` (forge_messaging
  passes it as tap payload, in-front notification too), else Today. Any payload
  not a reminder's or the workout's is an announcement's; the link opens only
  if it is an in-app path (`isAppLink`) this version's router matches and
  reads, past the start (not `/`, splash, onboarding, email verification or the
  suggested program), else Today. A page above the tabs (paywall, generator,
  workout) is pushed onto open pages so closing returns there, and the tap
  stays when that page is already open; a tab page is gone to. App versions
  before links open Today. The device also follows `announcements_<locale>_free`
  or `_premium` per the Premium entitlement, leaving the other, switching on
  change; while unknown the tier topics are left. Everyone stays on the plain
  topic, which pre-split app versions follow. Follows run one at a time, so
  two Premium changes never interleave. Without a push token (iOS without APNs
  token yet) nothing is followed (`follow` answers false) and, like a failed
  subscription, it is retried on the next resume.
  Allowing notifications never waits for the subscription. FCM auto-init is off
  in native config (`firebase_messaging_auto_init_enabled`,
  `FirebaseMessagingAutoInitEnabled`) and on only when following, so a device
  that never allows notifications gets no token. The push token is stored on
  the install's device record (Admin panel › Device records). Topics,
  foreground display and token are forge_messaging's; the app passes prefix,
  languages, segments `free`/`premium`, id 300, the payload and the `workout`
  channel, the same `NotificationChannel` `LocalNotifications` creates (the
  manifest's FCM default).
- **iOS push set-up**: APNs key W3KP8AP8K2 is uploaded to both Firebase
  projects (dev and prod). The first topic follow right after allowing may find
  no APNs token yet; it then follows at the next resume or start.
- **Sending announcements**: the admin Announcements page calls
  `sendAnnouncement` (Data model › Cloud Functions: idempotency and failure
  rules) for a language of `languages` and an audience (everyone, free,
  Premium), now or scheduled, after a confirmation that it cannot be recalled.
  Title ≤ 65, body ≤ 240 chars after trimming (UTF-16 units both sides; longer
  is cut off on most lock screens). Each send carries a random request id,
  reused for the same trimmed text and language; a new id only for other text
  or after a send went through, so a retry after an unclear failure never sends
  twice. History: `announcements/{requestId}`, latest 50. A request still
  `sending` 5 minutes after `requestedAt` shows as unknown (check a device
  before resending); nothing recovers it automatically. Messages carry Android
  channel `workout`, APNs `sound: default` and a 3-day TTL, so a dated
  announcement is dropped rather than arriving weeks late.
  - Schedule: defaults to the next full hour at least an hour away, admin's
    local time; under a minute or over 30 days away is refused with the reason,
    rechecked on Schedule. After a send the form keeps language and audience
    and returns to Now. Scheduled rows sort soonest first and can be cancelled
    after a confirmation; cancelled ones stay in history.
  - A test send goes to the admin's own devices, shows its result apart, is not
    recorded, and carries the link too.
  - Opens (layout C, https://claude.ai/artifact/NPkxZ34rm7zdjnJRpdt6V3): below
    Body, a choice of Today (default, no link), Programs, Program generator,
    Premium (paywall), Progress, An exercise, A catalogue program and Custom
    path…; beside it a search for the exercise or program (name or id, every
    status, first 20 by name, from the panel's own lists) or the path. A hint
    line says the link sent or what is missing. Confirmation and history say
    where it opens (a fixed screen by name, an item's link as its path). After
    a send the choice returns to Today. Destinations:
    `lib/admin/announcement_destinations.dart`, wired in
    `admin_bootstrap.dart`; the form is forge_admin's.

### Analytics

Decision: Firebase Analytics with the BigQuery export (no second analytics
tool), collection on by default with an opt-out, reports in the admin
Dashboard rather than a separate tool.

- **Collection**: Analytics and Crashlytics collect for every user in prod
  release builds unless "Share usage data" is off (Profile → Privacy).
  `settings.analyticsConsent`: false is off; true or null (never answered) is
  on. No consent page, in onboarding or over the tabs. Never the advertising
  ID, Android ID or IDFV; no ad personalisation signals. Privacy policy legal
  basis: legitimate interest with an opt-out; the owner accepts the KVKK/GDPR
  risk of not asking first.
- **Held until the answer is known**: a new install collects only once the
  stored answer is read. Until then Forge's telemetry holds events and screens
  (≤ 100), sends them in order on collect, drops them on a no or user change;
  user id and properties are set once collection starts.
- **User id**: the Firebase uid is the Analytics user id (and RevenueCat's app
  user id), joining events with Firestore and RevenueCat in BigQuery; cleared
  on sign-out, reset on account deletion.
- **Screen views**: `screen_view` whenever another page, sheet or dialog route
  comes in front, tab switches included, named by the route (names on the
  routes in `router.dart`), not widget class. A dialog or sheet without a route
  logs none.
- **Events and user properties**: the catalog is
  `lib/features/analytics/domain/analytics.dart`. Rules the code cannot say:
  - snake_case names; parameter values are codes and content ids, never free
    text; flags are `"true"` / `"false"` strings (Analytics takes no
    booleans).
  - `paywall_view` (the paywall A/B test's activation event) and
    `paywall_purchase` (its goal) keep their names and `layout` parameter
    unchanged. `moment` is `user` for a user-opened paywall; `offering` is
    left out when the store gives none.
  - `notification_tap`, not `notification_open`: Analytics reserves that for
    FCM and refuses it. `app_exception` is Crashlytics' own.
  - `premium_lock_tap`'s features are `PremiumFeature` in the analytics
    catalog, one per lock of Feature notes › Premium scope.
  - Only new entries are logged: `weight_log`, `measurement_day_save`,
    `cardio_log` not on edits; `program_create` / `program_edit` only on the
    builder's save (Save as program after a workout logs none).
  - `workout_start` is `free` or `program` at start and `past` when a new past
    workout is saved; `workout_complete` is live workouts only. An empty
    workout left again is no `workout_discard`. `workout_count` is the server's
    pre-workout count plus one, omitted when the server does not answer; then
    `first_workout_complete` follows the summary's first-ever.
    `personal_record` is one per record kind beaten.
  - `onboarding_step` fires each time a step shows, Back included (info
    pages and "plan being prepared" are not steps); `program` when the plan
    shows, then `tour`, and `permissions` once at the first prompt.
    `onboarding_obstacle` {`obstacle`} logs the answer when its info page
    shows. `onboarding_complete` fires when the suggestion is left.
  - `sign_up` is a guest linking (fires before email verification), `login`
    signing in to an existing account; an account with several methods names
    one (Apple, then Google, then email). `sign_out` is logged before signing
    out so it is still the user's; `account_delete` once the server deleted
    the data, before collection stops. Deletion resets Analytics, so the next
    guest is a new `first_open`.
  - `program_start` is `onboarding` when onboarding's plan starts the
    program, itself or from the program page it opens;
    `program_generate` counts every generation, Regenerate included.
    `exercise_search` is a search typed into an empty field, library or picker.
    `steps_connect`'s `granted` is whether steps can be read (iOS never tells a
    refusal). `rest_skip` also counts on the lock screen.
- **Checked**: events seen on the iOS simulator against dev; not yet on
  Android. Crashlytics symbol upload: the Runner's `flutterfire
  upload-crashlytics-symbols` phase reads `firebase.json` (Debug/Profile → dev
  app, Release → prod app). Debug builds make no dSYM, so the dev console lists
  them missing; only simulator crash reports are affected.
- **BigQuery**: Firebase linked on prod and dev. Google Analytics exports
  daily only (no streaming: Dashboard shows up to yesterday), all three apps,
  no advertising identifiers, into `analytics_<property>` in the `europe`
  multi-region. Crashlytics exports too (`europe`), for crash-free rates. The
  privacy policy's 14 months is Google Analytics' event and user data
  retention on both properties (prod 565341735, dev 565325900, account
  "Default Account for Firebase" 146870395) and the default partition
  expiration of `firebase_crashlytics` and `firebase_sessions` on dev and prod.
  Open: `analytics_<property>` (daily `events_` tables) gets a 14-month default
  table expiration once its first export lands.
- **Dashboard functions** (`forge_functions`; workout metrics in
  `functions/src/dashboard/metrics.ts`): BigQuery and RevenueCat metrics are
  read through admin-only functions, never from the browser. Each project's
  panel shows its own data. `dashboardNightly` (09:00 Europe/Istanbul) and
  admin-only `dashboardRefresh` store reports in `dashboard/`: 7/30/90-day
  periods (ending at the latest `events_` day), retention (8 complete weekly
  install cohorts, day 1/7/30), revenue and a status (`ok`, `no-data` before
  the first export, or `error` naming the failed parts; the others still
  written). Admin-only `dashboardRange` answers a custom range ≤ 366 days
  live. Admins read `dashboard`; `revenueEvents` and `dashboardRevenue` stay
  server-only.
  - Revenue: RevenueCat API v2 overview metrics, prod only (RevenueCat has one
    project, so the dev panel shows none). A daily copy in
    `dashboardRevenue/{day}`; a past day's MRR is the latest snapshot in the
    week up to it, read ascending (a descending id query needs an index).
    Deploying needs the `REVENUECAT_API_KEY` Functions secret (v2 key with
    `charts_metrics:overview:read`) on both projects.
  - `revenueCatWebhook` also stores every event in `revenueEvents/{event id}`.
    Trials and paid purchases count production events on prod, plus sandbox on
    dev; they join Analytics via the user id. Account deletion clears the uid
    from its `revenueEvents` (sums kept), before and again after the sign-in
    goes.
  - Users in crash-free and top issues are Crashlytics installations against
    Analytics' active app instances.
- **Dashboard page** (`/dashboard`, the panel's landing page): ten tiles over
  Growth, Funnel, Retention, Revenue, Usage and Quality, for 7, 30 or 90 days
  or a custom range, each with its change against the previous period. Reads
  every `dashboard` document on open and after Refresh now (client timeout
  540 s). A custom range lies in the 14 months up to the last day (timeout
  300 s; > 366 days refused before asking). Before the first export: no data
  yet, revenue snapshot only. Tile changes: counts in whole percent (none when
  the previous period is unknown or zero), shares in points to one decimal.
  - Paywall test: each report also counts the paywall A/B test's arms in its
    period alone, `paywall_view` by `layout` and `paywall_purchase` by `layout`
    and `plan`; conversion is purchases per view, Yearly/Monthly each plan's
    share of the arm's purchases (`dashboardConfig.paywallTest`). Analytics
    events, so opted-out users are missing; the verdict stays in Firebase A/B
    Testing. Reports stored before it show no card until the next refresh. A
    plan missing from the config counts in Purchases but has no column; add it
    to `config.ts` when the offering gains one.
  - Refunds and billing issues: a card of the latest `revenueEvents` with a
    `billingProblem` (`dashboardBilling`); events stored before Forge
    v0.112.0 have none.

### Admin panel

- **Menu**: left menu in groups (People, Content, App), opening on Dashboard.
  Dashboard is under Analytics above, Announcements under Notifications.
- **Users** (functions: Data model › Cloud Functions): email/uid search over a
  table of latest sign-ups with Load more. A user's page keeps every action in
  one panel (Premium grant/revoke, Sync from RevenueCat, password reset,
  admin grant/revoke, delete) and lists the user's devices. Premium grants:
  1 week, 1 month, 1 year, Lifetime; deletion is confirmed by ticking a box.
  Grant/revoke need RevenueCat write permissions on the `REVENUECAT_API_KEY`
  v2 key (`customer_information:customers:read_write`, with
  `customer_information:subscriptions:read` for the sync).
- **Device records** (`users/{uid}/devices/{installId}`): recorded for each
  signed-in user at launch, after every sign-in or account switch and when FCM
  issues a new token, but written only when user, model, platform, OS version,
  app version or push token changed since this install last wrote, or ≥ 24
  hours passed, so "last seen" is right to the day. The token is read only
  once FCM auto-init is on (notifications allowed), so no install gets one just
  for this. Before every sign-out (Account's and the email verification
  page's) the token is cleared from that user's record of this install, so
  test announcements stop reaching a device its admin left; best effort, gives
  up after 3 s (offline) and the sign-out goes on; the next user's record then
  carries the token. Recording is forge_messaging's `DevicesModule` (app
  passes the devices path), details forge_device's.
- **Support inbox** (`/support`): threads (Open and Closed, latest 100 each,
  live) beside the picked thread. A thread is New, Replied (set by sending a
  reply) or Closed. Reopen returns it to New, or Replied once replied to; a
  closed thread keeps the reply box and sending reopens it as Replied. A picked
  thread stays open when it moves lists. Replies go through `sendSupportReply`
  (Data model › Cloud Functions), ≤ 5000 chars, as Send reply or Send and
  close. Email comes from the bare getworkout.support@gmail.com and quotes the
  user's message. A failed send keeps the text and says why; resending the
  same text reuses the request id, so never emailed twice. A reply still
  sending after 5 minutes says it may not have been emailed. A sender with no
  email gets no reply box, only a note and Close. The Gmail app password is
  the Functions secret `SUPPORT_GMAIL_APP_PASSWORD`, also in the keychain
  under that name.
- **App settings** (`/app-settings`): the app's Remote Config keys in two
  groups: Paywall (`paywall_layout`, `paywall_benefits`) and Update and maintenance
  (`maintenance`, `maintenance_message` and the four version keys, checked as
  versions). Apps fetch within 12 hours.
  - `paywall_layout` and `paywall_benefits` stay editable while their A/B
    tests run; the page warns a
    change also reaches users outside the test, since A/B Testing's
    experiments are not in the template.
  - A key on the in-app default shows the app's default; editing publishes an
    explicit value. Setting a field back removes the change. Conditional values
    (A/B tests, language conditions) are listed read-only, never written; a
    default set by an experiment, rollout or personalization shows as such with
    no input.
  - Publishing confirms with only the changed keys and makes a new version,
    then reloads keeping edits that still differ. A publish refused as stale
    offers Reload; edits stay, compared against the reloaded values.
  - History: latest 20 versions with publisher (admin's email, or the Firebase
    console). An older one shows what restoring would change in these keys
    (defaults only; conditional values and other parameters stay); restoring
    publishes those defaults as a new version.
- **Exercises and Programs**: both lists are a table with a filter column and
  a one-line health summary whose Details opens the full list. Editors have
  separate Save (stays Live), Save as draft and Retire; blocking problems are
  summed up at the top, each leading to its field. Leaving an editor with
  unsaved changes asks first, and the browser asks before the tab closes,
  as the generator's rules do (one `UnloadGuard`, registered in
  `lib/admin/admin_bootstrap.dart` for all three).
- **Program editor**: edits `programs/{id}` and its `detail/main` in one
  transaction; a save is refused when either changed since loading, and keeps
  `contentHash` and unknown card fields, as the exercise editor does (unknown
  fields inside days and items are dropped, as the import rejects them).
  `daysPerWeek`, `equipment` and `minutes` are computed from the days on save
  and shown read-only. Every save, drafts included, must pass
  `programProblems` and have an unused id and unique name and order, since the
  import rejects an invalid file whatever its status; the 6 free / 23 premium
  split of live programs is catalogue health and never blocks, nor do
  weekly-set warnings. The picker offers live exercises; a new item takes the
  builder's defaults and the exercise's rest.
- **Table sorting and filters**: every Exercises and Programs column header
  sorts, a second click flips it. Until clicked the order is popularity
  (Exercises) and catalogue order (Programs); blanks last either way, ties fall
  back to the default order. Filters combine (AND).
  - Exercises "Problems only": an invalid document (covers every missing
    required field), one an error or warning names by id, or a live member of
    a family a finding is about; library-wide findings (coverage, an unused
    popularity name) name none.
  - "Unused by programs": no program of any status uses it; retired never
    counts as unused. Its own switch because unused exercises outnumbered real
    problems about 250 to 2.
  - Programs "Problems only": the editor would show a catalogue rule problem
    or weekly-sets warning.
  - Both lists read every program's days, one listener per `detail/main` (a
    collection group query would need a new rule); Programs also reads the
    exercise library for the rules.
- **Generator**: one draft of `generator/rules` edited over five tabs
  (Templates, Dosing, Volume, Selection, Areas) plus the Simulator; switching
  tabs keeps edits. Shares the publish bar, change table and history pane with
  App settings.
  - Changes: a changed field shows its old value; templates and splits match by
    id; a template added in the draft stays new whatever its id, editable only
    then. A split can be removed only while no template uses it. Number fields
    write only text that reads as a number; scores take negatives; chip lists
    keep stored order.
  - The server is the only validator: `generatorRulesCheck` runs a second after
    the last edit and before review; each problem leads to its tab and field.
    An edit that adds, removes or moves an item drops previous problems at
    once. Review and publish waits for a problem-free check of the current
    draft.
  - Review lists every change, the check's warnings for the draft against the
    loaded version's (standard answers with no program, a target muscle without
    direct work, a day under half the session) and takes an optional note
    (≤ 300). The page stays publishing until the new version loads. A `stale`
    refusal keeps the draft and offers Reload; the draft is then compared with
    the new version.
  - History: last 20 versions; picking one loads its rules into the draft
    (asking first with changes), and the publish says it restores that version
    while the draft is unedited since. Leaving with changes asks first; the
    browser asks before tab close or reload. With no rules published (version
    0) nothing is editable: the content import seeds the rules.
  - Simulator: runs `generateProgram` with `explain: true` against the
    published rules or the draft (sent as `rules`). Its answers are its own,
    kept across tabs, never part of the draft; a rules change drops answers
    they no longer offer. The draft runs only once checked without problems;
    with no changes or with problems it falls back to published, saying why.
    The server caches published rules for 60 s, so when a published run's
    version differs from the loaded one the page says so and shows weekly sets
    without targets. A scored exercise opens to its score's parts and the next
    candidates; weekly sets show against the level's targets plus the focus
    extra.
- **RevenueCat web script**: the admin web build bundles and loads it because
  `purchases_flutter` registers a web plugin. Harmless; revisit if the admin
  build is split from the app.
