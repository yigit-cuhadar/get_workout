# Google Play Console

How the app is declared there; the account itself is in the forge's
`LOCAL.md`.

No ads, no advertising ID (the manifest removes AD_ID); sign-in details give
reviewers a prod email account with promotional Premium (LOCAL.md); Health
apps: Activity and fitness, Nutrition and weight management, each Health
Connect read permission explained as shown only, never stored; target age 13+;
IARC "all other apps" with digital purchases; trader status confirmed with the
Terms URL; account deletion link is the policy's `#delete`. Data safety
declares, all collected, none shared, encrypted in transit: approximate
location, name, email, user IDs, purchase history, health and fitness info,
photos, in-app messages (support), app interactions, other user content, crash
logs, diagnostics and device IDs; only user IDs, purchase history, fitness
info and device IDs are required. The listing (title, short and full
description, icon, feature graphic, the App Store screenshots padded to 2:1)
is set through the Play API; category Health & Fitness; contact
getworkout.support@gmail.com and the `/support` page.

The Play app signing SHA-1 and SHA-256 and the upload key's SHA-1 are on the
prod Firebase Android app. App Check's Play Integrity is registered on prod,
its Cloud project linked in Play Console.
