# Subscription and paywall

What Premium covers: `spec/premium-scope.md`.

## Subscription wiring

`forge_purchases`, entitlement `premium`. RevenueCat when the platform's
public SDK key is passed by `--dart-define` (`REVENUECAT_IOS_KEY`,
`REVENUECAT_ANDROID_KEY`; never committed). Without one: the fake store in
debug and profile (its rows are on Profile), and in release
`UnavailableBackend`: nobody is Premium and the paywall says purchases are not
available yet. The signed-in uid is the RevenueCat user, guests too,
identified at startup and on every auth change, retrying failures.

## Premium gate

- `context.watchPremium()` (unknown, free, premium) for locks; `await
  context.requirePremium()` before a Premium feature
  (`lib/features/subscription/presentation/premium.dart`). Unknown never shows
  a paywall or a lock; `requirePremium` then says it is still checking.
- The client's value is UI only: paid data is enforced by `entitlements/{uid}`
  in the rules.

## Client vs server Premium

They can disagree: the fake store never reaches the server, and a real
purchase arrives seconds to minutes later. Features treat a server refusal of
Premium content as locked, whatever the client says. On dev
`tool/set_premium.sh` writes the entitlement for demos.

## RevenueCat webhook

`packages/forge_functions/src/revenuecat_webhook.ts` in the forge; every
response's `{reason}` shows in RevenueCat's delivery log. Contract:
https://www.revenuecat.com/docs/integrations/webhooks

- `Authorization` must equal the secret `REVENUECAT_WEBHOOK_AUTHORIZATION`
  exactly (the whole dashboard value, e.g. `Bearer <random>`), else 401.
  Header and body are never logged. The function is public, as RevenueCat has
  no Google credentials.
- Only 200 counts as delivered; anything else is retried about 5 times over 80
  minutes. So handled and ignored events answer 200, and only an Auth or
  Firestore failure 500.
- Sandbox and production events alike: App Review and TestFlight buy in the
  sandbox against prod, and that must unlock server content.
- A uid unknown to the project's Auth (the other project's, a deleted account)
  is skipped and its `entitlements/{uid}` deleted; anonymous RevenueCat ids
  are never written.
- After each event it reads the customer through the API
  (`REVENUECAT_API_KEY`) and rewrites `entitlements/{uid}` from it, every
  subscription and promotional grant included, whatever the payload says or
  the order events arrive in. A customer with no Premium and no record writes
  nothing (`no-premium`), so such a guest stays one the cleanup deletes.
- Only when RevenueCat cannot be read do the payload's rules apply (a TRANSFER
  then fails and is retried):
  - only events naming `premium` count; a grant never shortens known Premium;
  - cancellation keeps Premium to the period's end. Only a refund
    (`cancel_reason` CUSTOMER_SUPPORT) or EXPIRATION ends it, and not for a
    product other than the stored `productId` while stored Premium still runs
    (plan switch);
  - a billing issue runs to the end of the grace period, a temporary grant 24
    h. A missing expiry is lifetime only for NON_RENEWING_PURCHASE;
  - late, unordered or duplicated events (`lastEventMs`, `lastEventIds`):
    newer replaces the state, older only extends Premium still granted,
    already applied is a no-op.

## Paywall

`/paywall`, full screen. Prices and trial come from the store.

- Yearly is listed first whatever the store's order, and preselected. A trial
  shows only when the plan carries one. Restore and legal links are always
  visible.
- App Review (3.1.2(c)) wants the billed amount to be the most conspicuous
  price: the trial button names the trial ("Start 7-day free trial") and never
  a price such as "Try for $0"; a paid intro's or win-back discount's button
  reads "Subscribe".
- The terms under the button are one or two short sentences: price, period,
  trial length, auto-renewal, where to cancel (a lifetime plan says it does
  not renew). Every layout must show plans, price and button without scrolling
  on a 393×852 phone.
- A pending purchase shows a waiting card; dismissing it closes the paywall,
  and Premium unlocks by itself on approval. On an unclosable paywall the card
  has no dismissal.
- A successful restore closes the paywall; the result shows in a snackbar.

## Trial timeline

While the selected plan has a trial (and no win-back), a strip under the plans
shows today, "we remind you" two days before the end (only while the app may
notify and the trial is longer than that), and the day the price is charged
with the price per period.

## Trial reminder

A purchase starting a trial schedules one local notification two days before
it ends, at 10:00: none without notification permission or for a trial of two
days or less. It is cancelled once Premium is known not to be in a trial.

## Paywall moments

Besides `requirePremium` and Profile's card, the app offers the paywall by
itself only to a user known free whose settings have loaded; Premium or
unknown skips the moment unmarked.

- `onboarding`, once per user: when the program suggestion is left, any way,
  after the tour and the permission steps. Marked shown at once in
  `settings.seenTips` (`onboardingPaywall`), so it follows the account across
  devices and reinstalls.
- `workoutDone`: when the summary of every third workout from the first (1, 4,
  7 …) is left by Done, back or Open programs, not Edit. An unknown count
  (offline) never shows it, except for a `firstEver` workout.
- `appOpen`: only for a hard offering, below.

## Hard paywall from the store setup

The current offering's metadata `dismissible` false (JSON bool or the string
"false") makes the onboarding and `appOpen` paywalls unclosable until purchase
or restore; absent or anything else is closable. While plans load there is no
close; a failed load is closable, so nobody is trapped. Every other paywall is
always closable. Which installs get it is RevenueCat targeting in the
dashboard, not the app.

## Hard paywall on every app open

The onboarding moment is marked before it opens, so killing the app on it must
not let a hard-offering user in free. `appOpen` is never marked in `seenTips`.

- Due at each launch, each return from background, each time the entitlement
  turns inactive, and each time this paywall is gone without Premium (a
  redirect, a failed load that let it close).
- It waits until every open page is past the start, the app gate shows
  nothing, no account deletion runs and no other paywall is open.
- Premium ends it; unknown waits. A free user's offering loads once: soft or
  failed ends it until the next due open, hard opens the paywall.
- A pending purchase keeps it open until approved and is not remembered across
  a relaunch.
- A tap on a notification or the lock screen waits while this paywall or the
  onboarding one is open, closable or not, and leads on once it closed; it is
  dropped when the user changes meanwhile, or when it leads to a page that is
  open already, this paywall included.

## Hard paywall for paid traffic

Installs from Apple Search Ads. Once per install the AdServices token (iOS
14.3+, no consent or ATT prompt) goes from the device to Apple's attribution
API.

- Apple's final answer is kept on the device; no token counts as not
  attributed. Without a final answer (offline, Apple down) later launches
  retry only while the user is not past onboarding.
- If attributed, once the RevenueCat user is identified: custom attributes
  `ad_network` = `apple_search_ads` and `ad_campaign_id`, and the offering is
  reloaded, so the targeting rule serves offering `hard` (`default`'s
  packages, metadata `{"dismissible": false}`). An offering load waits up to 5
  s for an attribution in progress; slower, failed, not attributed, Android
  and the fake keep the soft one. Not attributed never clears the attributes.
- RevenueCat's own collection (`enableAdServicesAttributionTokenCollection`)
  is on for its charts only: it answers within 24 h, too late for this
  paywall.
- Which campaigns are hard is the rule's campaign id list, changed in the
  dashboard without an app update. A developer-mode device gets Apple's test
  record, campaign 1234567890.
- Apple Ads ad groups must not use age or gender targeting: Apple returns no
  attribution for them.
- Privacy: declared in App Privacy and `ios/Runner/PrivacyInfo.xcprivacy` as
  Advertising Data, linked, not tracking; no `NSUserTrackingUsageDescription`.

Open, in the RevenueCat dashboard (offering `hard` exists, `default` is
current):

1. Integrations, Apple AdServices: add the Apple Search Ads integration
   (Basic; Advanced only with an Apple Ads account), for charts.
2. Once a build has set the attributes for one customer: Targeting, new rule
   "Apple Search Ads → hard": `ad_network` is `apple_search_ads` AND
   `ad_campaign_id` is any of the hard campaign ids, Offering `hard`, all
   placements, Live. To test, add 1234567890 to a rule limited to a TestFlight
   app version, check on a developer-mode device, then remove it.

## Win-back offer

A lapsed subscriber the App Store offers a win-back (iOS 18+, Apple decides)
sees the free month on every plan carrying one, replacing any trial or intro
offer (`Plan.winBack`); buying applies it. Everyone else sees the paywall
unchanged.

- App Store Connect: `winback_1m_free` (monthly) and `winback_1m_free_yearly`
  (yearly), 1 month free in all 175 territories, for those who paid at least 1
  month and lapsed 1-12 months ago, not promoted on the App Store. The API
  refuses one before the subscription is approved and one starting sooner than
  two days ahead.

## Manage subscription

RevenueCat's Customer Center, set up in its dashboard. Where it cannot show
(fake store, error) and on Android the store's manage page opens; if that
fails, a snackbar.

- Not offered for granted Premium, told by the entitlement's store. So a
  subscriber who was also granted Premium has no button while RevenueCat
  reports the grant: `forge_purchases`' management URL cannot tell, as it
  falls back to the store's general page.
- Its cancel path offers "1 month free" through each plan's promotional offer:
  `retention_1m_free` (monthly), `retention_1m_free_yearly` (yearly). A
  claimed month arrives through the entitlement stream.
- Cancelling from the App Store's own page shows Apple's retention message
  "Cancel: 1 month free" (the owner's choice), its text per locale in
  `store/app_store_retention_message.txt`, without an image. The offers are
  `cancel_sheet_1m_free_monthly` and `cancel_sheet_1m_free_yearly` (paid at
  least 1 month, 12 months between offers). They exist only on the App Store
  Connect website.

## Paywall tests

Remote Config with Firebase A/B Testing (`forge_remote_config`). Experiments
are set up in the console only.

- `paywall_layout`: `a` (list), `b` (cards, the default; empty or unknown
  too), `c` (one plan).
- `paywall_benefits`: `rows` (default) or `table`, crossed with it. In the
  rows the one answering the onboarding obstacle comes first (`benefitOrder`).
- Startup activates the previous launch's fetch and fetches in the background
  (at most every 12 h in release), so both are stable per session, a new
  install sees the defaults in its first session and its arm from the second,
  and a failure leaves the defaults.
- `paywall_view` (activation) fires once per paywall open, when plans first
  show to a non-Premium user; `paywall_purchase` (goal) per purchase or trial
  start that granted Premium on the paywall, a pending one approved while it
  is still open included. One approved after it closed and a restore are not
  counted.
- Remote Config is fetched for every user; one who turned "Share usage data"
  off gets an arm but is never measured, and the privacy policy says so.

## Store set-up

**App Store**: group "GetWorkout Premium" with `getworkout.premium.monthly`
(7.99 USD) and `getworkout.premium.yearly` (39.99 USD, 7-day free trial), 175
territories, equalized prices.

- Billing grace period 16 days for all renewals, sandbox too. Small Business
  Program (15 % commission), entered in RevenueCat's iOS app so its revenue
  counts it.
- The owner's picks: Family Sharing off (Apple cannot turn it off again), no
  "Monthly with a 12-Month Commitment" plan, multiseat purchases allowed
  (Apple's default); no App Preview video, in-app event or offer codes for
  now.
- App Store Server Notifications (V2, production and sandbox) go to
  RevenueCat.

**Google Play**: the same product ids, each with one base plan (`monthly` P1M,
`yearly` P1Y, 7-day grace period), prices converted from USD by Play, and on
`yearly` the offer `free-trial` (7 days, users who never subscribed in the
app). Play's real-time developer notifications reach RevenueCat through the
Pub/Sub topic `Play-Store-Notifications` on `getworkout-prod`.

**RevenueCat**: one project, entitlement `premium`, offering `default`
(`$rc_monthly`, `$rc_annual`, metadata `dismissible: true`) and `hard`. The
Play products are `<product>:<base plan>`. Webhooks: sandbox events go to dev
and prod, production events to prod (each project skips unknown uids), each
with its own `REVENUECAT_WEBHOOK_AUTHORIZATION`.

## App Store listing

The texts per locale are `store/app_store_<locale>.txt`;
`store/app_store_en.txt` is the version after 1.0.0. Screenshots:
`workflow/store-screenshots.md`. Countries: `spec/languages.md` › Countries.

- The description's Free and Premium lists follow `spec/premium-scope.md`:
  change them together.
- Health & Fitness, Lifestyle; age 13+; copyright "2026 Yiğit Çuhadar";
  content rights "no third-party content"; the custom EULA is the Terms.
  iPhone only: availability on Apple silicon Macs and Vision Pro is off.
- App Privacy: 16 types, all linked, none tracking, the same as the privacy
  manifest. The paywall capture is both subscriptions' review screenshot.
  Review notes: guest sign-in, every Premium entry point, and the store review
  account of `LOCAL.md` as an optional way to see Premium.
- Screenshots are made in every app language; a store locale without an app
  language shows the English ones.
- Accessibility labels (iPhone): Dark Interface only, the one feature checked
  across the app.
- Creative assets (iOS 27's App Store) come from `tool/store/creative.py` into
  `store/creative/`, without text so one set serves every language: the
  product page header `header.png`, the search results image `search.png`, and
  `promo_yearly.png` and `promo_monthly.png`, the images of the two promoted
  subscriptions. Both are promoted on the product page, yearly first;
  RevenueCat completes a purchase started there.
- The regulated medical device declaration ("No") and attaching an app's first
  subscriptions to a version exist only on the App Store Connect website, not
  the API.
- A promoted purchase cannot be added to a review submission through the API:
  it enters review with the submission that carries its subscription's
  version.
