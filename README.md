# GetWorkout

A workout app for everyone who trains, beginner to advanced: pick or build a program, log today's workout set by set, and see your progress. Its signature is an interactive **3D body model** to browse exercises by muscle and to show weekly training volume.

Built end to end with AI coding agents (Claude Code), from product spec to App Store submission.

## Status
- **iOS 1.0.0** submitted to App Review (Nov 2026); TestFlight builds since.
- **Android** builds and runs; release bundles signed, Google Play setup in progress.
- **419 live exercises**, most with approved 3D animations.
- English and Turkish.

## Features
Programs and a program generator · workout logging (sets, supersets, drop sets, RIR/RPE, rest timer) · history and editing · progress, strength and training-volume views · 3D body model · cardio and steps · body measurements and calculators · subscription and paywall · notifications · analytics · a Flutter web admin panel.

## Tech
- **Flutter / Dart** with Bloc, get_it and go_router; feature-first structure (`lib/features/*`).
- **Firebase**: Auth, Firestore, Storage, Cloud Functions, Remote Config, Analytics, Crashlytics, Cloud Messaging; separate dev and prod projects.
- Built on the shared packages of [MobileAppForge](https://github.com/yigit-cuhadar/MobileAppForge) (auth, purchases, notifications, health, 3D model viewer, app gate…).
- **Tests**: 270+ test files with bloc_test, mocktail and fake_cloud_firestore.
- **CI** (GitHub Actions): format, analyze, content validation, tests (including DST edge cases), Widgetbook build.

## How it is built
`SPEC.md` is the single source of truth: product decisions, data model, feature notes and the current state. Any agent, in any tool, resumes the work from there.

---
Yiğit Çuhadar · [LinkedIn](https://www.linkedin.com/in/yigitcuhadar/) · [GitHub](https://github.com/yigit-cuhadar)
