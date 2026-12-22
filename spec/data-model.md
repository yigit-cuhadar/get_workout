# Data model

Firestore. Server timestamps; client-generated ids. Codes are in
`spec/vocabulary.md`. Who may read and write each path, and every field limit,
is the table at the top of `firestore.rules`.

## Content

Read by any signed-in user, guests included; written with the admin claim.
Anyone signed in can also read the `draft` animation documents; the app shows
them to admins only.

**`exercises/{id}`**

| Field | Type | Notes |
|---|---|---|
| `status` | `draft` \| `live` \| `retired` | Clients read all, show only `live`; never hard-deleted |
| `loggingType`, `mechanic`, `laterality`, `level`, `force`, `movementPattern`, `position` | code | |
| `grip`, `gripWidth` | code? | |
| `equipment` | code[] | 1+ |
| `equipmentAlternatives` | `{items: code[]}[]`? | 0-3 other sets of 1+ codes, none equal to `equipment` or each other; the exercise is doable with any one set. Content files write `code[][]`; Firestore has no arrays of arrays, so the import stores `{items}` |
| `mainMuscles` | code[] | 1-2 |
| `secondaryMuscles` | code[] | 0-4 |
| `family` | string | Groups variations, e.g. `bench_press` |
| `familyRank` | int | Easier to harder within the family |
| `pinnedAlternatives`, `excludedAlternatives` | id[] | Admin overrides of the computed list |
| `defaultRestS` | int | |
| `incrementKg` | number? | Weight step. The import stores a double, the admin panel (web) an int for whole numbers: readers accept both, and hashing treats `2` and `2.0` alike |
| `popularity` | int | Lower sorts first |
| `generatorTier` | code | Generator only; absent counts as `standard` |
| `stressAreas` | code[]? | 1-5 sensitiveArea codes; the generator never gives the exercise to a user who marked one. Absent is none |
| `l10n.<lang>` | map | `name`, `aliases[]`, `setup[]`, `execution[]`, `mistakes[]`, `safety?`, `cues[]` |
| `updatedAt` | timestamp | Clients sync incrementally on this |
| `contentHash` | string | SHA-256 written by the import; a mismatch marks a document edited elsewhere |

Alternatives are computed on the device: same main muscle and movement
pattern, the user's equipment first, then popularity; pinned ones first,
excluded ones never. Variations: the same `family`, by rank.

**`exercises/{id}/animation/main`**: `recipe` (compact JSON text, since a
recipe is full of arrays of arrays), `updatedAt`, `contentHash`. Format:
forge_motion's library documentation. Written by the import from
`content/animations/<id>.json` while its status is `approved`, without the
file's `status`, `note` and unapproved mistakes; deleted otherwise, except
that `fix` keeps the published one. `animation/draft` holds a recipe not yet
approved. Muscles are the exercise's own.

**`animationKits/main`**: `kits` (compact JSON text of the approved kits in
`content/animations/_kits.json`, once for all recipes), `updatedAt`,
`contentHash`. `animationKits/draft` holds every kit.

**`programs/{id}`** (catalogue card): `status`, `premium`, `level`, `goal`,
`daysPerWeek`, `lengthWeeks?`, `equipment[]`, `minutes` (`{min, max}`),
`dayList[]` (`{name, exercises}`, so a locked premium program lists its days),
`equipmentProfile` (`full_gym` \| `home_gym` \| `dumbbells` \| `bodyweight` \|
`bands`, for filtering; every exercise fits it directly or through an
alternative set), `order` (unique int, default sort), `l10n.<lang>.{name,
summary}`, `updatedAt`, `contentHash`. The content validator computes and
checks `equipment`, `minutes` and `dayList`; a card without readable `minutes`
or `dayList` shows without them. Seeded from `content/programs/<id>.json`,
card and `days` together.

**`programs/{id}/detail/main`**: `days[]` (shape below, no `targetKg`),
`updatedAt`, `contentHash`. Readable when the program is not premium
(`premium` absent or exactly false; the rule fails closed) or the reader has
an active entitlement.

## Per user

Read and written by the owner only, unless noted.

**`users/{uid}`**

- `profile`: `goal`, `level`, `daysPerWeek`, `equipment[]`, `sex`,
  `birthYear`, `heightCm`, `weightKg`, `targetWeightKg`,
  `onboardingCompletedAt` (server time; its presence means onboarding is
  done). `equipment` is changed by adding and removing single codes, so codes
  of a newer app version survive.
- `settings` (an absent field is its default; a change writes only the fields
  it changes, so a default nobody touched is not stored):
  - `weightUnit` (`kg` \| `lb`), `lengthUnit` (`cm` \| `in`); by default
    pounds and inches in the US, Liberia and Myanmar;
  - `themeMode` (`system` \| `light` \| `dark`), `language` and `weekStart`
    (absent or unknown is automatic);
  - `effortScale` (`feel` \| `rir` \| `rpe`; the legacy `off` reads as
    `feel`), `askEffort` (absent is true), `progression` (`off` \| `autofill`;
    absent is suggest);
  - `restTimer` (`enabled`, `defaultS`, `notify`, `alert`: `chimeVibrate` \|
    `chime` \| `vibrate` \| `off`), `keepScreenOn` (absent is true);
  - `warmups` (`scheme`: `off` \| `light` \| `standard` \| `full` \| `custom`;
    `custom[]` of `{percent, reps}`; `scope`: `every` \| `firstPerMuscle`);
    `autoWarmups` is its legacy form;
  - `barWeightKg`, `ezBarWeightKg`, `trapBarWeightKg`, `plates[]` (`{weightKg,
    pairs}`), only while customised; `platesInWorkout` only when off,
    `platesCollapsed` only when collapsed;
  - `reminders.workout` (`enabled`, `minute`), `reminders.measurement`
    (`enabled`, `everyWeeks` 1, 2 or 4, `from`, `minute`);
  - `stepGoal`, `trackedMeasurements[]`, `strengthCardExerciseId` (absent is
    automatic), `seenTips[]`, `muscleHintPlays`;
  - `analyticsConsent`: written by `forge_account`, never by the settings
    feature (`spec/account-and-privacy.md` › Analytics consent).
- `progressionSteps`: exercise id to weight step in kg, at most 1,000.
- `favoriteExerciseIds[]`.
- `activeProgram`: `programId`, `schedule` (ISO weekday `"1"`-`"7"` to program
  day index 0-6; 1-7 entries; a day may be on several weekdays or none),
  `nextDayIndex`, `nextDate` (`YYYY-MM-DD`), `movedFrom?` (`YYYY-MM-DD`, the
  next day's planned date before it was moved earlier; training weekdays up to
  it rest), `startedAt` (device clock). Legacy: one with `weekdays[]` instead
  of `schedule` reads as those weekdays doing the days in turn, until the next
  write replaces it.
- Old documents may hold `exerciseNotes`, which nothing reads.

**`users/{uid}/customExercises/{id}`**: id `custom_` + 20 letters or digits;
`name` (1-60), `loggingType`, `mainMuscles[]` (1+), `secondaryMuscles[]`,
`equipment[]`, `note?` (1-500). At most 500 per user, checked by the app:
rules cannot count.

**`users/{uid}/programs/{id}`**: `name` (1-60), `origin` (`own` \| `catalog`
\| `generated`), `sourceId?`, `lengthWeeks?` (1-52), `days[]` (1-7),
`premium?` (true on a copy of a premium ready-made program and its duplicates;
`spec/programs.md`), `updatedAt`. Starting a catalogue program copies it here,
so catalogue edits do not change it.

- `days[]`: `name` (at most 40, may be empty), `items[]` (1-20)
- `items[]`: `exerciseId`, `sets` (1-10), `repMin`/`repMax` or `durationS`,
  `restS`, `targetKg?`, `group?` (same letter: a superset of 2 or a circuit of
  3+; rest runs after the last item of each round)

**`users/{uid}/workouts/{id}`**: `startedAt`, `finishedAt` (not before
`startedAt`), `programId?`, `dayIndex?`, `name` (1-100), `note?` (at most
1,000), `exerciseIds[]` (for lookups), `exercises[]` (1-40). Unknown fields
are refused.

- `exercises[]`: `exerciseId`, `name`, `loggingType`, `mainMuscles[]`,
  `secondaryMuscles[]` (copied so history survives edits and deletions),
  `group?`, `note?`, `sets[]`
- `sets[]`: `type`, `weightKg?`, `reps?`, `durationS?`, `toFailure`, `rir?`,
  `note?`, `drops[]?` (`weightKg`, `reps`), `done`

**`users/{uid}/exerciseStats/{exerciseId}`**: `records` (`heaviestWeight`,
`bestE1rm`, `bestSetVolume`, `mostReps`, `longestDuration`; each `value`,
`date`, `workoutId`), `last` (`date`, `workoutId`, `sets` of the latest
workout: "last time"), `history[]` (one point per workout, at most 1,000:
`date`, `workoutId`, `bestE1rmKg?`, `volumeKg`, `set`, `workoutName`, `failed`
when a working set was Failed). `set` is the set that made the record, or the
workout's best working set. Unknown fields are refused. Rebuilt from that
exercise's workouts whenever one is edited or deleted; stats lacking `set` or
`workoutName` are rebuilt when their Strength page opens.

**`users/{uid}/cardio/{id}`**: `type`, `date`, `durationS` (1-86,400),
`distanceKm?`, `calories?`, `avgHeartRate?`, `incline?`, `note?` (at most
500).

**`users/{uid}/bodyEntries/{id}`**: `date`, `weightKg?`, `measurements` (cm:
neck, shoulders, chest, waist, abdomen, hips, left/right upper arm, forearm,
thigh, calf), `photos` (`front` \| `right` \| `left` \| `back` to the storage
path, which holds the revision; see Storage). Body fat is derived from the
measurements and the profile, never stored. A quick weight log has only
`weightKg`; a measurement day fills all three.

**`users/{uid}/devices/{installId}`**: `model`, `platform` (`ios` \|
`android`), `osVersion`, `appVersion`, `pushToken?` (FCM token, absent while
none), `lastSeenAt` (server time, also the token's update time). Created and
updated by the owner's app, read only by admins and functions. `installId` is
32 random hex digits made on first run and kept in the app's support
directory: it survives updates, a reinstall gets a new one. When the app
writes it: `spec/admin-panel.md` › Device records.

**`users/{uid}/feedback/{id}`** (Help & feedback): `uid`, `email?` (reply
address), `message` (1-2,000), `source` (`profile` \| `rating`), `appVersion`,
`platform`, `osVersion`, `deviceModel`, `locale`, `status` (`open` \|
`replied` \| `closed`; the panel shows `open` as New), `createdAt`,
`lastReplyAt` once replied. The owner, guests included, may only create.
Admins read through the collection group `feedback` (index in
`firestore.indexes.json`) and change only `status`, to `replied` only once
`lastReplyAt` exists.

**`users/{uid}/feedback/{id}/replies/{requestId}`**: `message`, `to`,
`subject`, `status` (`sending`, `sent`, `failed`), `sentBy`, `sentByEmail`,
`requestedAt`, once sent `sentAt` and `messageId` (SMTP Message-ID). Written
only by `sendSupportReply`; read by admins.

Account deletion and guest cleanup remove everything under `users/{uid}`,
subcollections added later included.

## Server-written

No client writes any of these.

**`entitlements/{uid}`**: `premium`, `expiresAt` (Firestore timestamp; the
webhook converts), `productId` (absent when no event named one), `lastEventMs`
and `lastEventIds` (ordering, redelivery). Written by the RevenueCat webhook,
by the admin panel's `adminGrantPremium`, `adminRevokePremium` and
`adminSyncPremium` (which rewrite it from RevenueCat) and by
`tool/set_premium.sh` on dev. Read by the owner only. The rules use only
`premium` and `expiresAt`.

**`announcements/{requestId}`** (read by admins): `locale`, `title`, `body`,
`audience` (`everyone` \| `free` \| `premium`; absent is everyone), `link?`
(app path; absent is Today), `status` (`scheduled`, `sending`, `sent`,
`failed`, `cancelled`), `sentBy` (uid), `senderEmail?` (absent on older rows;
the history shows the uid), `requestedAt`, `scheduledFor?`, once sent `sentAt`
and `messageId` (FCM), once cancelled `cancelledBy` and `cancelledAt`. Tests
are not recorded.

**`generator/rules`** (no client access): `version` (int from 1),
`publishedAt`, `publishedBy` (uid, or `import` for the seed),
`publishedByEmail`, `note?`, `restores?` (the version a restore brought back),
`rules`. Every publish also writes a write-once copy to
`generator/rules/versions/{n}`. Seeded from `content/generator/rules.json`.
The shape of `rules` is the validator in `functions/src/generator/rules.ts`;
what each part does: `spec/programs.md`.

**`generator/options`** (read by any signed-in user; written with every
publish): what the app needs to ask the generator's questions: the rules'
`version`, splits with the answers each fits, session lengths, how many focus
and skip areas may be picked, and each area's muscles, so the pickers paint
and take taps for exactly the muscles the rules act on.

**`dashboard/{id}`** (read by admins): the Dashboard's stored reports.

**`revenueEvents/{event id}`** and **`dashboardRevenue/{day}`** (no client
access): every RevenueCat webhook event, and the daily revenue snapshot. Both
feed the Dashboard (`spec/analytics.md` › Dashboard functions).

## Storage

`users/{uid}/photos/{entryId}/{pose}-{revision}.jpg`, revision being the
capture time in ms (a retake is a new file; the old one is deleted). Owner
only, JPEG, at most 5 MB.

## Cloud Functions

Exported from `functions/src/index.ts`, configured in
`functions/src/config.ts`. Inputs, outputs and refusal codes
(`details.reason`, mapped by app and panel) are in each function's file, the
shared ones in the forge's `packages/forge_functions/src`; below is only what
the code does not make obvious. Admin functions need the `admin` custom claim,
set by `tool/set_admin.sh`.

### Accounts

- `deleteAccount` (callable): deletes the caller's `users/{uid}` recursively,
  `entitlements/{uid}`, Storage `users/{uid}/` and, last, the auth user, so a
  partial failure can be retried; a step succeeds when nothing is left. An
  account with a provider must have signed in within 5 minutes. With a fresh
  Apple authorization code it first revokes the user's Apple tokens, using a
  client secret signed by the secret `APPLE_SIGN_IN_KEY` (the .p8 of key
  W3KP8AP8K2; team, key and client id in `config.ts`); if Apple refuses,
  nothing is deleted. After the auth user is gone it deletes
  `entitlements/{uid}` again, so a racing webhook event leaves nothing; later
  events skip the uid. RevenueCat keeps its customer and events until the
  store subscription, the user's to cancel, ends.
- `guestCleanupNightly` (scheduled): deletes, as `deleteAccount` does, every
  guest (no linked provider) unused for 90 days and without
  `entitlements/{uid}`. This also removes guests left behind by signing in to
  an existing account.
- `revenueCatWebhook` (HTTPS, secret `REVENUECAT_WEBHOOK_AUTHORIZATION`):
  writes `entitlements/{uid}` and `revenueEvents`;
  `spec/subscription-and-paywall.md`.

### Announcements and support

- `sendAnnouncement`, `cancelAnnouncement` (admin callables),
  `sendScheduledAnnouncement` (Cloud Tasks queue): push to the audience's FCM
  topic, `announcements_<locale>` plus `_free` or `_premium`.
  - Idempotent per request id: never sent twice. Only an FCM error that
    certainly means "not accepted" records `failed`, and a retry of the same
    id may then resend; any other error leaves it `sending`, never sent again.
    Different text or another link needs a new id.
  - `link` must be an app path (forge's `isAppLink`: one leading `/`, at most
    256 characters, no whitespace, control character or backslash, `%` escapes
    that decode as UTF-8); sent as FCM `data.link`.
  - Scheduled, 1 minute to 30 days ahead (Cloud Tasks' limit), is a Cloud Task
    named after the request id that sends only a request still `scheduled`, so
    a cancelled or doubly delivered one sends nothing. A failed scheduled send
    is recorded, never retried.
  - A test goes only to the push tokens of the caller's own devices.
- `sendSupportReply` (admin callable, secret `SUPPORT_GMAIL_APP_PASSWORD`, the
  Gmail app password of getworkout.support@gmail.com): emails the reply
  through Gmail SMTP to the thread's `email`, stores it under `replies` and
  sets the thread `replied` (or `closed`) with `lastReplyAt`. Idempotent in
  the same way: only a failure certainly before handover records `failed`;
  timeouts and dropped connections leave it `sending`, never resent.

### Admin panel

- Users pages: `adminListUsers`, `adminFindUser`, `adminGetUser`,
  `adminGrantPremium`, `adminRevokePremium`, `adminSyncPremium`,
  `adminSetAdmin`, `adminDeleteUser` (workout fields:
  `functions/src/users/extras.ts`).
  - Secret `REVENUECAT_API_KEY`, a RevenueCat v2 key with
    `customer_information:customers:read_write` and
    `customer_information:subscriptions:read`, and
    `charts_metrics:overview:read` for the Dashboard. A RevenueCat 403 means
    the key lacks a permission.
  - The list reads and sorts every Auth user per call, as Auth lists in no
    useful order; fine to tens of thousands.
  - The Premium tag follows RevenueCat, else the server's record. A grant is a
    RevenueCat promotional `premium`; revoke ends only promotional grants;
    store subscriptions are never touched.
  - A changed admin claim reaches the user's token within an hour. An admin
    cannot demote or delete themself.
  - `adminDeleteUser` runs `deleteAccount`'s steps but cannot revoke Apple
    tokens (no fresh code) or cancel a store subscription.
- `appSettingsGet`, `appSettingsPublish`, `appSettingsHistory`: the Remote
  Config template, only the keys of `appSettingsConfig.keys`. A publish writes
  only changed keys' default values and keeps conditional values, other
  parameters, groups and conditions. Refused as stale if the template changed
  since loading, and as locked for a key whose default is an experiment,
  rollout or personalization. The version description (`Admin panel · <email>[
  · restores version N]`) is how the history knows the publisher, since the
  Admin SDK's user is the service account.
- `dashboardNightly` (scheduled), `dashboardRange`, `dashboardRefresh`,
  `dashboardBilling` (admin callables): `spec/analytics.md` › Dashboard
  functions.

### Generator

- `generateProgram` (callable, `functions/src/generator`): a program from the
  user's answers, the published rules and the live exercises. Active
  entitlement only; an admin always may, and may also send unpublished rules
  and ask why each exercise was picked. Each instance caches rules for 60 s
  and live exercises for 5 minutes, so changes show after that.
- `generatorRulesGet`, `generatorRulesCheck`, `generatorRulesPublish`,
  `generatorRulesHistory` (admin callables): a publish not based on the
  current version is refused as stale; it writes `generator/rules`, its
  version copy and `generator/options` in one transaction.
