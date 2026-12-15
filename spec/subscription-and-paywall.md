# Subscription and paywall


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
  its Free and Premium lists following `spec/premium-scope.md`;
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
