# get_workout

Built with MobileAppForge. This repo is cloned at `apps/get_workout` inside the
forge; follow the forge's `AGENTS.md`. In a clone without the forge around
it, read `https://raw.githubusercontent.com/yigit-cuhadar/MobileAppForge/main/AGENTS.md`
and the `workflow/` files beside it.

- State of the app and what to do next: `SPEC.md`. How its features behave: `spec/`, one file per area. The app's own procedures: `workflow/` (`animations.md`: writing exercise animations).
- Run: `flutter run` (debug and profile use the dev Firebase project, release uses prod)
- Check before every commit: `dart format lib tool test && flutter analyze`, then `flutter test --timeout 60s <the test files of what changed>`; CI runs them all
- Security rules tests (`rules_test/`) run on the Firebase Emulator in CI only, never on this machine
- Admin panel (Flutter web, `lib/main_admin.dart`, code in `lib/admin/`): `flutter run -d chrome -t lib/main_admin.dart` against dev, with an account that has the admin claim; `tool/deploy_admin.sh <dev|prod>` deploys it to Firebase Hosting

Scripts in `tool/`; each prints or opens with its own usage. Those that reach a
Firebase project read a Google access token for it from `GOOGLE_ACCESS_TOKEN`.

- `validate_content.dart`: checks the exercises, programs and animations in `content/`
- `import_content.dart`: validates, then writes only what changed to a project
- `seed_demo.dart`: fills a dev account with demo data for store screenshots
- `set_admin.sh`: grants or revokes the admin claim
- `set_premium.sh`: grants or removes server-side Premium on a dev project
- `animation/`: the exercise animation tools (see `spec/exercise-animations.md`)
