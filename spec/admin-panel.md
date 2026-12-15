# Admin panel


- **Menu**: left menu in groups (People, Content, App), opening on Dashboard.
  Dashboard is under Analytics above, Announcements under Notifications.
- **Users** (functions: `spec/data-model.md` › Cloud Functions): email/uid search over a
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
  (`spec/data-model.md` › Cloud Functions), ≤ 5000 chars, as Send reply or Send and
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
