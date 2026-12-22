# Account and privacy

## Account page

- The Data row reads backed up when the server takes pending writes within 2
  s, so a normal write never flashes "Waiting to sync". No time is recorded.
- Subscription row: the paywall when free, Manage subscription for a
  subscription, nothing while checking or with lifetime or granted Premium.
- A failed sign-out offers Retry, which signs out without asking again.
- A guest gets the guest card (create an account, or sign in to an existing
  one), the subscription row and "Delete my data".

## Analytics consent

Built by `forge_account`, wired in `lib/features/account`. What is collected
when it is on: `spec/analytics.md` › Collection.

- `settings.analyticsConsent` is per user, never per device, guests included:
  linking keeps it, signing in to an existing account takes that account's
  answer. False is off; true and absent (never answered) collect.
- Nobody is asked: no consent page. The "Share usage data" switch (Profile →
  Privacy) saves an explicit true or false.
- Collection starts off natively (Info.plist, AndroidManifest.xml), so a fresh
  install collects nothing until the signed-in user's answer is known. Later
  launches start from that user's last answer on this device.
- When the user changes or is unknown, collection is off until their stored
  answer is read, and stays off if the read fails. An absent answer counts as
  yes only from the server: a cached copy without one may predate a no given
  on another device.
- Turning it on first deletes crash reports recorded before.
- A deletion underway does not follow consent, so the deleted document (read
  as no answer) never turns collection back on.

## Legal pages

`legal/` holds the privacy policy, the terms, `kvkk.html` (Turkish KVKK
notice) and `support.html`, live on prod at `/privacy`, `/terms`, `/kvkk` and
`/support`. The app links only the policy (Profile → Privacy, in the browser);
the policy links the KVKK notice. `LegalLinks.privacyUrl`
(`lib/app/legal_links.dart`) is the only place the address is written: the
Android build reads that line into `R.string.privacy_policy_url` for Health
Connect's `PrivacyPolicyActivity`.

What the texts rest on, the owner's decisions:

- body data rests on performance of the contract, with no consent step;
- analytics rest on legitimate interest with an opt-out; the owner accepts the
  KVKK/GDPR risk of not asking first;
- the controller is the owner, by name and full address;
- analytics data is kept 14 months. Account deletion leaves analytics and
  crash data until they expire (14 months; Crashlytics 90 days), the
  RevenueCat record, `revenueEvents` without the uid, and support email
  threads; the policy says so;
- Gmail (getworkout.support@gmail.com) is named as a processor;
- Firebase's advertising-ID code stays linked; the policy says no advertising
  identifier is used for tracking;
- no KVKK standard contracts: transfers abroad (Google/Firebase, RevenueCat,
  Apple) are listed. No VERBİS mention;
- the terms are the custom EULA with Apple's minimum terms; minimum age 13 or
  the local age of digital consent; Turkish law and Istanbul courts.

`ios/Runner/PrivacyInfo.xcprivacy` declares UserDefaults CA92.1, no tracking,
and the same collected types as the App Privacy answers: change them together.

## Deleting an account

Account → "Delete account" ("Delete my data" for a guest) opens a page saying
what is deleted, then a confirmation dialog. A store subscription is not
cancelled.

1. The router holds everyone in place, so the vanished profile cannot open
   onboarding and rewrite the user's document. The workout in progress stops
   being kept and synced. Pending writes are sent, 10 s at most; offline fails
   with nothing asked or deleted. Then the callable `deleteAccount` deletes
   (`spec/data-model.md` › Cloud Functions).
2. An account with a credential needs a sign-in from the last 5 minutes, else
   the app asks for a renewed one (password, or a button per linked provider)
   and goes on with no second tap. A guest skips that. Picking another account
   in the provider's sheet brings the dialog back, saying so.
3. With Apple linked it is always Apple first: the app signs in with Apple
   again and passes the fresh authorization code, with which `deleteAccount`
   revokes the app's Apple tokens before deleting anything (App Store
   5.1.1(v)). Not Firebase's own revocation, which fails with
   `invalid-credential` on a device. A closed sheet, a failed sign-in or a
   refused revocation deletes nothing.
   - Failures on this path never show the password error: offline and a
     different Apple account keep their own messages, `invalid-credential`,
     `wrong-password` and anything else show the delete failure, a closed
     sheet says nothing.
4. Once the server deleted the data, and still signed in so nothing of the
   next guest is touched, the app removes the user's kept workouts file,
   cancels every scheduled notification, records no consent for them, resets
   the analytics id and unsent crash reports, and clears Firestore's offline
   copy. Then it signs out and a new guest starts at onboarding. A local
   leftover is logged, not reported. An offline copy that could not be cleared
   is cleared at the next start, after 5 s at most to send what the new guest
   entered: offline that is lost, as the deleted data must leave the device.
- If only the sign-in is left (the function's `details.reason`), the user
  stays held on the page, which offers only a retry.
- A function not deployed or not callable shows as not available yet, never as
  done. Any other failure before the data went gives the workout back.

## Email verification

Blocking: `forge_auth`'s `EmailVerificationPage` at `/verify-email`.

- Only email and password accounts must verify; Google or Apple next to it
  counts as verified; guests are not asked.
- Creating or linking an email account mails the link at once. A failed send
  still signs up; Resend covers it.
- Until verified the router shows this page instead of the app, at start and
  after signing in too; then it goes on like the splash gate (Today, or
  onboarding).
- No "I've verified" button: the page reloads the user every 4 s while
  visible, and at once when shown again. Resend counts down 60 s from the last
  link this session sent, or after `too-many-requests`; a page opened in a
  later session can send at once.
- Changing the address uses Firebase's verify-before-update-email on the same
  account (same uid and data); the page then waits for the new address and
  Resend targets it. With email enumeration protection on,
  `email-already-in-use` may go unreported; the link then fails when opened.
- `requires-recent-login` is first answered with this session's password (in
  memory only, dropped on sign-out or deletion); without it the user is asked
  to sign in again. Signing out from there starts a new guest on onboarding
  and deletes nothing.
- Confirming an email change revokes the session, so Firebase signs the user
  out. With this session's password the guest start signs in to the new
  address. Without it (app restarted) the user lands as a new guest on
  onboarding and signs in with the new address; the data stays on the account.
  Open: not checked on a device.
- Email templates are Firebase's defaults in both projects (sender
  `noreply@<project>.firebaseapp.com`, link handled at
  `https://<project>.firebaseapp.com/__/auth/action`, locale en); they are
  changed in the console under Authentication > Templates.

## Hosting

- Legal pages: hosting target `legal` on prod, https://getworkout-prod.web.app
  (`firebase deploy --only hosting:legal --project getworkout-prod`).
- Admin panel: target `admin`, getworkout-dev.web.app on dev and
  getworkout-admin.web.app on prod, deployed with `tool/deploy_admin.sh
  <dev|prod>`.

## Google sign-in set-up

Android's Credential Manager needs the signing certificate's SHA on the
Firebase Android app: the debug keystore's SHA-1 and SHA-256 are on dev, the
Play app signing SHA-1 and SHA-256 and the upload key's SHA-1 on prod. Play's
signing certificate is read from a split APK of the API's `generatedApks`.

## App Check

Monitoring only; nothing is enforced. When to enforce is in `SPEC.md`'s Open
list.

- App Attest is registered for the iOS app on dev and prod, Play Integrity on
  prod. The iOS target is 15.0, so forge_firebase's DeviceCheck fallback
  (below iOS 14) never runs and needs no DeviceCheck key.
- Storage and the app's callables can be enforced once nearly every request is
  verified. Firestore, `sendAnnouncement` and the other admin callables cannot
  until the admin web build, which does not activate App Check, gets a
  reCAPTCHA Enterprise provider. `revenueCatWebhook` is HTTP and stays as is.
- A debug build prints its token in the native log; add it to the dev project
  in the console (App Check, Apps, Manage debug tokens), one per install.
- Enforcing is per product (API `services/<service>`, `enforcementMode:
  ENFORCED`).
