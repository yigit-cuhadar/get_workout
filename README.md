<p align="center">
  <img src="store/screenshots/en/feature_graphic.png" alt="GetWorkout: a program that fits your week, 419 exercises in 3D and progress you can see" width="100%">
</p>

<p align="center">
  <a href="https://apps.apple.com/app/apple-store/id6836913044?pt=129814031&amp;ct=github&amp;mt=8"><img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="Download on the App Store" height="48"></a>
</p>

<p align="center">
  <b>Live on the App Store</b> · Google Play in closed testing · 24 languages · iOS and Android from one Flutter codebase
</p>

# GetWorkout

A gym app for everyone who trains, from the first week to the tenth year.
Answer ten questions and get a program that fits your goal, your days and
your equipment. Learn every exercise on a 3D body, log each set in two taps,
and watch your strength climb.

## See it move

<table>
  <tr>
    <td align="center" width="50%"><img src="docs/readme/demo_exercise.webp" alt="Tapping the chest on the 3D body, then the Barbell Bench Press animation" width="300"></td>
    <td align="center" width="50%"><img src="docs/readme/demo_logger.webp" alt="Logging warm-ups and a working set, then the rest timer" width="300"></td>
  </tr>
  <tr>
    <td align="center"><b>Find it on the body.</b> Tap a muscle, pick an exercise, watch it performed in 3D with the working muscles in color.</td>
    <td align="center"><b>Log a set in two taps.</b> Last time's numbers are already filled in; the rest timer starts by itself.</td>
  </tr>
</table>

## Screens

<p align="center">
  <img src="docs/readme/01_benchm.webp" width="24%" alt="Spot form mistakes in 3D">
  <img src="docs/readme/02_strength.webp" width="24%" alt="Watch your strength climb">
  <img src="docs/readme/03_sets.webp" width="24%" alt="Enough sets for every muscle">
  <img src="docs/readme/04_logger.webp" width="24%" alt="Your next weight, worked out">
</p>
<p align="center">
  <img src="docs/readme/05_plan.webp" width="24%" alt="A plan built for you">
  <img src="docs/readme/06_today.webp" width="24%" alt="Know what's ready to train">
  <img src="docs/readme/07_body.webp" width="24%" alt="Weight, body fat, measurements">
  <img src="docs/readme/08_lock.webp" width="24%" alt="Rest timer on your lock screen">
</p>

## What it does

### A plan that fits you

Ten questions about your goal, level, days and equipment give a program laid out over your week. Or pick one of 29 ready-made programs, let the generator build one, or write your own with supersets and circuits.

### Every exercise in 3D

419 exercises, each animated on a 3D body with the muscles it works in color. 795 common mistakes play on the model with the problem area ringed in red.

### A logger that keeps up

Every set shows what you lifted last time and today's target. Warm-up sets, the plates to load per side, effort in one tap, and a rest timer on the lock screen with −15 s, +15 s and Skip.

### Progress you can see

Estimated one-rep max and records for every lift, weekly sets per muscle on the body, a recovery map, body weight with a 7-day average, measurements and progress photos. Steps and cardio come in from Apple Health.

## In numbers

| 419 | 795 | 29 | 24 | 5 |
|:-:|:-:|:-:|:-:|:-:|
| exercises animated in 3D | form mistakes shown on the model | ready-made programs | languages | countries at launch |

## Status

- **iOS**: version 1.0.0 passed App Review and went live in December 2026
  in the US, the UK, Canada, Australia and New Zealand. Version 1.1.0, with
  24 languages, is in review.
- **Android**: the same build is in Google Play's closed testing.
- **Free and Premium**: logging, the full exercise library and six programs
  are free; Premium is a monthly or yearly subscription.

## How it is built

GetWorkout is one of the apps built with
[MobileAppForge](https://github.com/yigit-cuhadar/MobileAppForge), my system
for building Flutter + Firebase apps with AI coding agents. The product
decisions are mine; the agents write, test and review the code, draw the
design studio and run the store uploads.

- **Flutter / Dart**: Clean Architecture by feature (`lib/features/*`), Bloc
  and Cubit state, `get_it`, `go_router`.
- **Firebase**: Auth, Firestore, Storage, Cloud Functions, Remote Config,
  Analytics, Crashlytics and Cloud Messaging, with separate dev and prod
  projects. Subscriptions run through RevenueCat.
- **3D**: one rigged body model drives the exercise animations, the muscle
  picker and the volume and recovery maps.
- **A web admin panel** (Flutter web) for exercises, programs,
  announcements, users and the support inbox.
- **Tests and CI**: more than 270 test files (`bloc_test`, `mocktail`,
  `fake_cloud_firestore`); GitHub Actions runs format, analyze, content
  validation, the tests and the Firestore rules tests on every pull request.
- **`SPEC.md`** is the app's state: decisions, open work and what is next;
  `spec/` holds the data model and how each area behaves. Any agent in any tool resumes the work from there.

## License

The source is public so it can be read. It is not open source: all rights
are reserved, see [LICENSE](LICENSE).

---

Yiğit Çuhadar · [LinkedIn](https://www.linkedin.com/in/yigitcuhadar/) · [GitHub](https://github.com/yigit-cuhadar)
