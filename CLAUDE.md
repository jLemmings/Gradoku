# Gradoku

A colour-sorting puzzle game in Flutter for Android, iOS, web, Windows, macOS and Linux. Players swap tiles until the grid is a smooth gradient. Design decisions are in `PLAN.md`; repository setup is in `README.md`.

**Never commit or push.** Leave changes uncommitted for review.

**Keep this file current.** Update it in the same change when commands, structure or rules here stop being true.

## Commands

```sh
flutter run                                    # -d windows | chrome | <device>
flutter test                                   # unit and widget tests
flutter test --coverage && dart run tool/check_coverage.dart 90
flutter test integration_test -d <device>      # uses its own saved data
flutter analyze
dart format .
(cd firebase && npm ci && npm test)            # security rules; needs Java 25
```

Before finishing a change, `dart format .`, `flutter analyze` and `flutter test` must all be clean.

### Golden tests

`test/golden/` compares screenshots. They only match on Linux, so they are skipped elsewhere. After an intended visual change, update them on Linux with the Flutter version from `pubspec.yaml`, and look at every changed image:

```sh
flutter test -t golden --update-goldens
```

On failure CI uploads the differences as the `golden-failures` artifact.

## Structure

- `lib/src/domain/`: game rules, colour maths and level generation. Pure Dart: no Flutter imports.
- `lib/src/data/`: saved data, repository interfaces and their `shared_preferences` implementations.
- `lib/src/data/firebase/`: optional sign-in, syncing and the leaderboard. The only place that imports Firebase packages.
- `lib/src/state/`: `ChangeNotifier` controllers. No state-management package.
- `lib/src/ui/`: widgets. They talk to controllers and never to repositories. The app opens on `home/home_screen.dart`, which opens `game/game_screen.dart` on top.
- `firebase/`: security rules and their tests, the account deletion page, and [how to set up a project](firebase/README.md).
- `test/helpers/`: `AppHarness` starts the whole app on fakes and presses Play unless told not to; `solutionFor` returns the swaps that solve a board.

Import Material from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.

## Rules that are easy to break

- **Levels must never change.** They are generated from their index, and players' best scores belong to those exact boards. The checksums in `level_generation_test.dart` must stay the same; add levels only at the end. Changes to `SeededRandom`, `palette.dart`, `shuffler.dart` or the catalog's existing entries alter them. Use `SeededRandom`, never `dart:math`'s `Random`.
- **Every pair of tiles** in a level must differ by at least its `tileDistance`. That is 0.02 for the first 120 levels and then falls to 0.011 at level 1000. The tests check all levels.
- **Anchor patterns must not be symmetric**, or a mirrored board looks solved when it isn't.
- **A tile's identity is its solved position:** `board.tiles[position] == position` means it is home.
- **Undo doesn't give the move back.** Otherwise players could test swaps for free.
- **Changing the saved JSON** needs a new key (now `progress.v2`) and a migration. Changing what is synced also affects `firestore.rules`, and older versions of the app still write the old format.
- **The device's copy comes first.** The game never waits for syncing and works fully without an account. `Progress.merge` must never lose a solved level, except to a newer reset.
- **Leaderboard names are stored as two numbers** that index the word lists in `player_name.dart`. Only add words at the end. Their number and `levelCount` are also limits in `firestore.rules`; publish the rules before the app.
- **Joining the leaderboard is always the player's choice**, and names never come from the account or free text.
- **Syncing and the leaderboard are hidden** if `firebaseConfigFor` returns null. Development builds use the project `gradokue-dev`, releases use `gradoku-8c1e5`. In `firebase_config.dart`, only put public values, never a service account key.
- **`BuildInfo`'s constructor fields stay required.** With defaults, `dart fix` deletes the `--dart-define` lookups.
- **The win countdown** needs `pump`, not `pumpAndSettle`, in tests. Settling runs it out and loads the next level.

## Tests

Every change needs tests. CI fails below 90% line coverage or if a file in `lib/` is never loaded by a test. `layout_test.dart` runs every grid shape on six screen sizes at 1× and 2× text, so fix overflows rather than excluding a size.

## CI and releases

- `ci.yml` runs on every push: the checks in `check.yml`, then the builds. Releases run the same checks before building. Every branch except Renovate's and release-please's also publishes a pre-release tagged `dev-<branch>`. Each push adds its APK there and keeps the earlier ones.
- `build.yml` is shared by `ci.yml` and `release-please.yml`. It builds Android, plus any platforms listed in the repository variable `EXTRA_PLATFORMS` (`linux windows apple web`). Only Android is on for now.
- **The released app is never published on GitHub**, only on Google Play. Releases build just an `.aab`, which stays an artifact of the Release run and which `tool/ci/publish_play.sh` uploads to the track in the variable `PLAY_TRACK` (default `internal`). Google trusts the workflow on `master` directly, so there is no key; renaming that branch or moving the repository to another owner breaks it. GitHub releases hold the changelog; only dev pre-releases have files.
- The Play listing's texts and images are in `docs/store/listing/`. Pushing a change there to `master` replaces the listing on Google Play (`store-listing.yml`). Keep it, the form answers in `docs/store/README.md` and `PRIVACY.md` true when features, permissions or stored data change.
- The release key is only in the GitHub environment `release`, which only `master` can use. The dev key is a normal repository secret.
- Pin actions to a commit with the version in a comment. Keep jobs that sign in to Google Play (`id-token: write`) free of Flutter and package code.
- `data_extraction_rules.xml` and `backup_rules.xml` list the only file Android may back up. If saved data moves to another file, list that instead.
- APKs and bundles must be signed with the real dev or release key. `build.yml` checks the certificate fingerprint and fails otherwise.
- To build and publish an existing release, run `release-please.yml` by hand with its tag. Re-running the whole workflow skips the build, because the release already exists.
- Upload build outputs with `archive: false` and download them with `skip-decompress: true`, so nobody gets an APK inside a zip.
- Prefix variables in `build.yml` with `GRADOKU_`. Tools read generic names such as `CHANNEL`.
- `dev-release-cleanup.yml` deletes a branch's pre-release along with the branch.
- When on, iOS and web are only compiled, and macOS builds are unsigned.
- The Flutter version is set once, in `pubspec.yaml`. Renovate updates it. Gradle, the Android Gradle plugin and Kotlin stay on the versions in Flutter's own template (`templateDefault...` in its `gradle_utils.dart`); Renovate skips them, so check them when Flutter changes.
- Call scripts in workflows as `bash tool/ci/x.sh`. Files committed from Windows aren't executable.
- Check workflow changes with [actionlint](https://github.com/rhysd/actionlint).

Commit messages follow Conventional Commits (`feat:`, `fix:`, `chore:`, ...), because release-please derives versions and the changelog from them. Don't edit `CHANGELOG.md` or the version in `pubspec.yaml` by hand.
