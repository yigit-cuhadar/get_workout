# Admin panel

Flutter web from this repo (`lib/main_admin.dart`). Its server side:
`spec/data-model.md` › Cloud Functions. The Dashboard: `spec/analytics.md`.
Announcements: `spec/notifications.md` › Sending announcements.

## Users

Search by email or uid over the latest sign-ups. A user's page keeps every
action in one panel (Premium grant and revoke, Sync from RevenueCat, password
reset, admin grant and revoke, delete) and lists the user's devices. Premium
grants: 1 week, 1 month, 1 year, Lifetime. Deletion is confirmed by ticking a
box.

## Device records

`users/{uid}/devices/{installId}`, for the admin's Devices list and test
announcements. Recording is forge_messaging's `DevicesModule`, the details
forge_device's.

- Recorded at launch, after every sign-in or account switch and when FCM
  issues a new token, but written only when something changed since this
  install last wrote, or after 24 hours. So "last seen" is right to the day.
- The token is read only once FCM auto-init is on (notifications allowed), so
  no install gets one just for this.
- Before every sign-out the token is cleared from that user's record of this
  install, so test announcements stop reaching a device its admin left. Best
  effort: it gives up after 3 s and the sign-out goes on. The next user's
  record then carries the token.

## Support inbox

`/support`: threads, Open and Closed (the latest 100 each, live), beside the
picked one.

- A thread is New, Replied or Closed. Reopen returns it to New, or Replied
  once replied to; a closed thread keeps the reply box, and sending reopens it
  as Replied. A picked thread stays open when it moves lists.
- Replies go through `sendSupportReply`, at most 5,000 characters, as Send
  reply or Send and close. The email quotes the user's message.
- A failed send keeps the text and says why; resending the same text reuses
  the request id, so it is never emailed twice. A reply still sending after 5
  minutes says it may not have been emailed.
- A sender with no email gets no reply box, only a note and Close.

## App settings

`/app-settings`: the app's Remote Config keys, Paywall (`paywall_layout`,
`paywall_benefits`) and Update and maintenance (`maintenance`,
`maintenance_message` and the four version keys, checked as versions). Apps
fetch within 12 hours.

- The paywall keys stay editable while their A/B tests run; the page warns
  that a change also reaches users outside the test, since experiments are not
  in the template.
- A key on the in-app default shows it; editing publishes an explicit value.
  Conditional values are listed read-only, never written; a default set by an
  experiment, rollout or personalization shows as such with no input.
- Publishing confirms with only the changed keys. One refused as stale offers
  Reload; edits stay, compared against the reloaded values.
- History: the latest 20 versions. Restoring one publishes its defaults of
  these keys as a new version; conditional values and other parameters stay.

## Exercises and Programs

- Both lists are a table with a filter column and a one-line health summary
  whose Details opens the full list. Blocking problems in an editor are summed
  up at the top, each leading to its field.
- Editors have separate Save (stays Live), Save as draft and Retire.
- Leaving an editor with unsaved changes asks first, and the browser asks
  before the tab closes, as the generator's rules do (one `UnloadGuard`,
  registered in `lib/admin/admin_bootstrap.dart` for all three).
- Lists sort by any column; until clicked the order is popularity (Exercises)
  and catalogue order (Programs), and blanks come last either way. Filters
  combine (AND).
- Exercises "Problems only": an invalid document, one an error or warning
  names by id, or a live member of a family a finding is about. Library-wide
  findings name none. "Unused by programs" is its own switch, because unused
  exercises far outnumber real problems; a retired exercise never counts as
  unused.
- Programs "Problems only": the editor would show a catalogue rule problem or
  weekly-sets warning.
- Both lists read every program's days, one listener per `detail/main`: a
  collection group query would need a new rule.

## Program editor

Edits `programs/{id}` and its `detail/main` in one transaction.

- A save is refused when either changed since loading. It keeps `contentHash`
  and unknown card fields, as the exercise editor does; unknown fields inside
  days and items are dropped, as the import rejects them.
- `daysPerWeek`, `equipment` and `minutes` are computed from the days on save
  and shown read-only.
- Every save, drafts included, must pass `programProblems` and have an unused
  id and unique name and order, since the import rejects an invalid file
  whatever its status. The 6 free / 23 premium split of live programs is
  catalogue health and never blocks, nor do weekly-set warnings.
- The picker offers live exercises only.

## Generator

One draft of `generator/rules` edited over five tabs (Templates, Dosing,
Volume, Selection, Areas) plus the Simulator; switching tabs keeps edits.

- Templates and splits match by id; a template added in the draft stays new
  whatever its id, editable only then. A split can be removed only while no
  template uses it.
- The server is the only validator: `generatorRulesCheck` runs a second after
  the last edit and before review, and each problem leads to its tab and
  field. An edit that adds, removes or moves an item drops previous problems
  at once. Review and publish waits for a problem-free check of the current
  draft.
- Review lists every change and the check's warnings for the draft against the
  loaded version's (standard answers with no program, a target muscle without
  direct work, a day under half the session), and takes an optional note (at
  most 300).
- A `stale` refusal keeps the draft and offers Reload; the draft is then
  compared with the new version.
- History: the last 20 versions. Picking one loads its rules into the draft,
  and the publish says it restores that version while the draft is unedited
  since.
- With no rules published (version 0) nothing is editable: the content import
  seeds the rules.
- Simulator: runs `generateProgram` with `explain: true` against the published
  rules or the draft. Its answers are its own, kept across tabs, never part of
  the draft. The draft runs only once checked without problems; with none
  changed, or with problems, it falls back to the published rules, saying why.
  The server caches published rules for 60 s, so when a published run's
  version differs from the loaded one the page says so and shows weekly sets
  without targets.

## RevenueCat web script

The admin web build bundles and loads it because `purchases_flutter` registers
a web plugin. Harmless; revisit if the admin build is split from the app.
