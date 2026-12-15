# Help, feedback and the review prompt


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
