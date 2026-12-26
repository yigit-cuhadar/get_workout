# Help, feedback and the review prompt

## Help & feedback

- Two entries: Profile's "Help & feedback" (source `profile`) and "Write to
  us" in the review prompt (source `rating`), which opens the form above the
  asking page. The reply email is prefilled with the account's, an Apple relay
  included; empty for a guest.
- Sending writes `users/{uid}/feedback/{id}` without waiting for the server,
  so offline it goes out later. The form checks what the rules check; a later
  refusal is only logged. Unreadable device details are sent empty.
- No email or push announces a new message: it arrives in the admin Support
  inbox (`spec/admin-panel.md` › Support inbox).
- The form, use cases and the inbox's domain, data and cubits are
  forge_support's. The app passes the path, sources, strings and analytics
  event, and keeps the inbox page.

## Review prompt

forge_review with `FeedbackModule.reviewRules`: first once two workouts were
counted or the app was opened on three different days, whichever comes first;
later only at a summary with a new record, at least 30 days after the last
ask; never twice in one app version.

- Moments: each workout summary counts once by workout id; each app open
  (Today at launch, each resume) counts the local day once.
- The user's first-ever workout summary counts but never asks.
- On a free user's summary it asks while the summary shows; the workout
  paywall comes on Done.
- Today asks only while in front with nothing over the tabs (paywall, workout,
  dialog, sheet); a day counted while covered asks at the next uncovered open.
- An ask is recorded when decided, so closing the app on it counts, and one
  covered before it shows is spent unseen. The history is in shared
  preferences: a reinstall restarts it.
- The app's own question comes first, kept by the owner (2026-12-22) though
  Google Play's in-app review rules forbid an opinion question before the
  prompt: yes opens the platform's prompt, which decides whether to show (iOS
  at most 3 a year, never in TestFlight); no offers the feedback form.
