# Gradoku: implementation plan

Gradoku is a colour-sorting puzzle game built with Flutter. Each level is a grid of colour tiles that together form a smooth 2D gradient. Most tiles start shuffled, and the player swaps them back into the right order. Later levels have bigger grids and colours that are harder to tell apart.

## Decisions

| Topic       | Decision                                                                 |
| ----------- | ------------------------------------------------------------------------ |
| Layout      | **A · Zen Canvas** (see [Layout](#layout); mockups in `docs/mockups/`)    |
| Platforms   | Android, iOS, web, Windows, macOS, Linux                                 |
| Dev builds  | Every push to a feature branch publishes an installable pre-release. **Only Android is built for now.** Windows, macOS (unsigned) and Linux are ready and can be turned on with the repository variable `EXTRA_PLATFORMS`. iOS and web are built in CI only, to check they compile, with nothing to install. See [§5](#dev-builds-on-every-feature-branch). |
| App ID      | `ch.joshuahemmings.gradoku` (`flutter create --org ch.joshuahemmings`)   |
| Toolchain   | Flutter 3.50.4 (stable), Dart 3.14.4; pinned in `pubspec.yaml`           |
| State       | Plain `ChangeNotifier` + `ListenableBuilder` (no extra state library)    |
| Lints       | `very_good_analysis`                                                     |
| Persistence | `shared_preferences` behind a `ProgressRepository` interface             |
| Sync        | Optional. Firebase Authentication (Google) and Firestore; see [firebase/README.md](firebase/README.md) |
| Leaderboard | Optional, for players who sign in. Ranked by total stars; see [Leaderboard](#leaderboard) |
| Git         | Repo is initialised, but Claude never commits or pushes                  |

## 1. How the game works

### Board
- An N×N (later N×M) grid. Four corner colours are blended across it in **OKLab**, a colour space where equal steps look equal to the eye.
- **Anchors** are tiles that never move, marked with a small dot. Early levels use the four corners. The first level of each pack fixes the whole frame; the last ones only two corners. No pattern may be symmetric, or a mirrored board would look solved.
- Every other tile is shuffled. The shuffle can never come out already solved.

### Play
- Tap one tile and then another to swap them, or drag a tile onto another.
- A tile in its correct place shows a soft check or glow. This can be turned off in settings.
- The level is complete when every tile is in its correct place.
- Undo is available, but the move still counts. There is no move limit.

### Difficulty curve
Difficulty goes up in three ways:
1. **Grid size:** from 4×4 to 14×18, including rectangles such as 6×9. The largest are tall, to fit phones.
2. **Fewer anchors:** from the whole frame down to two corners.
3. **Colours closer together:** the corner colours are chosen nearer to each other in OKLab, so neighbouring tiles differ less.

Levels come in **packs** of 10, 1000 levels in all. A pack has one grid size, and its levels have fewer and fewer anchors.

- **Levels 1–120:** a new grid size in every pack, up to 12×12. The contrast starts high in each pack and falls within it.
- **Levels 121–1000:** eleven larger sizes with eight packs each. The colours get closer with every level: the most similar pair of tiles goes from 0.02 apart to 0.011 (ΔE in OKLab).

### Scoring
- `minSwaps = tiles − cycles(permutation)` is the fewest swaps that can solve the board.
- Stars: ★★★ for at most `minSwaps × 1.25` moves, ★★ for at most `× 2`, ★ for finishing the level.
- For each level the app saves the best move count and the most stars earned.

### Level generation
- Each level is generated from a **seed** (`levelIndex → seed`), so it comes out the same every time. This makes levels easy to test and means no level data ships with the app.
- `LevelCatalog` maps each index to `LevelSpec(rows, cols, anchors, seed, tileDistance, contrast)`.
- Corner colours come from the seed, within lightness and chroma limits so every colour can be shown on screen. Every pair of tiles, not only neighbours, differs by at least the level's `tileDistance`, so no level comes down to guessing.

## 2. Architecture

```
lib/
  main.dart                     loads saved data, starts the app
  app.dart                      MaterialApp and theme
  src/build_info.dart           version, branch and commit from --dart-define
  src/domain/                   pure Dart, no Flutter imports
    color_math.dart             sRGB <-> OKLab, lerp, ΔE
    seeded_random.dart          generator that never changes between SDKs
    palette.dart                corner colours, minimum tile difference
    level_spec.dart             LevelSpec + AnchorPattern
    level_catalog.dart          index -> LevelSpec, pack layout
    board.dart                  tiles, swap, isSolved
    shuffler.dart               seeded shuffle, never already solved
    scoring.dart                minSwaps, stars
    level.dart                  a generated, playable level
  src/data/                     Progress, Settings, repository interfaces
    prefs_repositories.dart     shared_preferences implementations
  src/state/                    game, progress and settings controllers
  src/ui/                       home/, game/, levels/, settings/, theme/, about sheet
test/                           mirrors lib/, plus golden/ and helpers/
integration_test/               plays level 1 end to end
tool/                           coverage check and CI scripts
```

Rules:
- `domain` has no Flutter imports and can be tested on its own.
- UI code never reads `SharedPreferences` directly; it always goes through a repository.
- All randomness takes a seed. No `Random()` without one.

### Syncing
- The device's copy is the main one. `SyncController` sends changes two seconds after the last one, and also syncs when the app opens, returns or closes.
- Each sync is a transaction that reads the saved copy, merges and writes. For each level the most stars and the fewest moves win.
- A reset while signed in raises a counter, and results from before it are dropped everywhere. A reset while signed out only affects the device.
- Progress remembers the account it was synced with. If someone else signs in, the app asks whether to add it or replace it.
- Before creating a document, the app checks that the account still exists, so a device that is still signed in can't bring a deleted account's data back.

### Leaderboard
- Players are ranked by total stars, and the same number of stars gives the same rank. Best moves per level would be a poor ranking, because many players reach the minimum.
- Seeing it needs an account. Being on it is a separate choice, which can be undone at any time.
- Names are a colour and an animal from fixed lists, never typed. This keeps players anonymous, and there is nothing to moderate. Two players can have the same name.
- `LeaderboardController` updates the score after every sync, and only for players who joined.
- Deleting an account also deletes the entry. The security rules refuse one without the other.
- The list shows the best 50. Everyone else on it still sees their own rank.
- Scores are sent by the app and could be faked. The rules only refuse impossible ones.

## 3. Layout

Layout **A · Zen Canvas** was chosen. Rendered mockups of all three candidates are in `docs/mockups/`. To regenerate them, edit `docs/mockups/source/mockups.html` and run `docs/mockups/source/render.ps1`.

![Layout A · Zen Canvas](docs/mockups/layout-a-zen-canvas.png)

Alternatives considered: [comparison](docs/mockups/layout-comparison.png) · [B · Level Map](docs/mockups/layout-b-level-map.png) · [C · Chapters + Tabs](docs/mockups/layout-c-chapters.png). Single screens are in `docs/mockups/screens/`.

- The app opens on a **start screen** (concept 1 in `docs/mockups/start-screen/`): a mixed-up board next to the sorted one, a Play button, and all levels below. Once a level is solved, the top shows the next level instead. Play stays within reach while scrolling.
- Play opens the next unsolved level. The back button returns to the start screen, and an unfinished level is kept until another one is opened.
- A top bar shows `Gradoku`, the level number and a `⋮` menu (settings, About).
- Under the board: move count, best score and an undo button.
- **Win:** the colours sweep across the board, the stars animate in, and the next level loads automatically.
- **Swipe up** to open the level sheet: a grid of small gradient previews grouped by pack, with stars and locks.
- **Wide screens** (desktop and web): the board stays square and centred, and the level sheet becomes a side panel that stays open.

## 4. Tests ("entire app")

| Kind        | Scope |
| ----------- | ----- |
| Unit        | colour math (known OKLab values, round trip), palette limits and minimum ΔE, catalog determinism, shuffler (seeded, never solved), board swap and isSolved, minSwaps against brute force on small boards, stars, controllers (moves, undo, win, unlocking), repositories with a fake store |
| Widget      | game screen, tile tap and drag swaps, win overlay and auto-advance, level sheet (locks, stars, selecting a level), settings, wide-screen side panel, DEV badge and About build info shown only on the dev channel |
| Golden      | board, tile states, level sheet, win overlay. These run only on Linux CI so font differences between machines don't cause false failures. |
| Integration | `integration_test`: launch the app, solve level 1 by tapping, check that level 2 unlocks and survives a restart |
| Coverage    | CI fails below **90 %** line coverage or if a source file has no tests |

Write domain logic test-first.

## 5. CI/CD

### `.github/workflows/ci.yml` (every push to every branch, plus manual runs)
CI runs on pushes rather than on pull requests, so each commit gets one run and pull requests still show its result as their status check.

1. **check** (`ubuntu-latest`)
   - `dart format --output=none --set-exit-if-changed .`
   - `flutter analyze`
   - `flutter test --coverage`, then the coverage threshold check
2. **integration** (`ubuntu-latest`): the integration test on Linux under Xvfb
3. **build** (needs both; `build.yml`, shared with releases):
   - `ubuntu-latest`: `apk --release`, `linux --release`, `web --release` (web is only compiled)
   - `windows-latest`: `windows --release`
   - `macos-latest`: `macos --release`, `ios --release --no-codesign` (iOS is only compiled)

   Each job uploads its installable output as a workflow artifact.
4. **dev-release** (needs `build`): on every branch except `renovate/**` and release-please's own. See below.

Flutter is installed with `subosito/flutter-action`, which reads the version from `pubspec.yaml` (`flutter-version-file`). The version is set in one place, and Renovate can update it. Each branch's runs share a concurrency group with `cancel-in-progress`, so a new push cancels the run that is already going.

### Dev builds on every feature branch
Every push to a branch, `master` included, publishes a **GitHub pre-release** that you can install from on any supported device. Opening it on the device and tapping the file is enough. Workflow artifacts would not work for this, because they need a GitHub login and are wrapped in a zip.

**Release per branch**
- Tag `dev-<branch-slug>`, e.g. `feature/level-sheet` becomes `dev-feature-level-sheet`.
- Title: `Dev · <branch> · <newest version>`.
- Marked `--prerelease` and `--latest=false`, so it never shows up as the latest release.
- Each push adds its files to the branch's release and moves the tag. Earlier versions stay available until the branch is deleted.
- The release notes list the commit, the run link and how to install on each platform.
- The `dev-*` tags don't match release-please's `vX.Y.Z` pattern, so release-please ignores them.

**Files in each dev release**

| Platform | File | How to install |
| -------- | ---- | -------------- |
| Android  | `gradoku-<slug>-<version>.apk` (one APK for all CPU types) | Open the file and allow installing from this source. App ID `ch.joshuahemmings.gradoku.dev`, named **Gradoku Dev**, so it installs alongside the store app. |
| Windows  | `gradoku-<slug>-<version>-windows-x64.zip` | Unzip and run `gradoku.exe`. The Visual C++ runtime DLLs are included in the zip, so it runs on a fresh Windows install. |
| macOS    | `gradoku-<slug>-<version>-macos.zip` (runs on Intel and Apple silicon, signed for local use only) | Unzip and run `xattr -dr com.apple.quarantine gradoku.app` once. Recent macOS versions no longer offer right-click → Open for unsigned apps. |
| Linux    | `gradoku-<slug>-<version>-linux-x64.tar.gz` | Unpack and run `./gradoku`. Needs GTK 3, which most desktop Linux systems have. |
| iOS, web | — | Built only to check they compile. An installable iOS build needs a paid Apple Developer account. Added later. |

**Version and build info**
- Dev builds are versioned `<pubspec version>-dev.<run_number>` with build number `<run_number>`. Android only installs a build over an older one, and the run number keeps going up, so newer builds always install over older ones.
- The build passes `--dart-define=GRADOKU_CHANNEL=dev`, `GIT_SHA` and `GIT_BRANCH`. The app shows a small **DEV** badge in the top bar, and the About screen shows the branch and commit, so testers can tell which build they're running.

**Android signing**
- Every dev APK is signed with one shared **dev keystore**, stored as GitHub secrets. Without it, each CI runner signs with its own debug key, and a new build can't install over an older one.
- The build fails if the secrets are missing or the APK's certificate isn't the expected one, so a throwaway key can never slip through.
- `android/app/build.gradle.kts` reads a `-Pdev=true` Gradle property to turn on `applicationIdSuffix ".dev"` and the "Gradoku Dev" app name.

**Cleanup:** `.github/workflows/dev-release-cleanup.yml` runs when a branch is deleted (the `delete` event) and runs `gh release delete dev-<slug> --cleanup-tag --yes`. Merged branches therefore don't leave dev releases behind.

**Permissions:** only the `dev-release` and cleanup jobs get `contents: write`. Every other job has read access only.

### `.github/workflows/release-please.yml`
- `googleapis/release-please-action`, `release-type: dart`. It bumps the `pubspec.yaml` version and writes `CHANGELOG.md`.
- Config files: `release-please-config.json` and `.release-please-manifest.json`.
- When a release is created, a job builds the `.aab` for Google Play, without the `.dev` suffix and signed with a separate **release keystore**. It is uploaded to Google Play and stays an artifact of the workflow run. The released app is never published on GitHub.
- Commit messages must follow **Conventional Commits**.

### `renovate.json`
- `config:recommended`, covering pub packages, GitHub Actions and the Flutter SDK version.
- Updates wait until they are 7 days old, so that a compromised release can be noticed first.
- Patch and minor updates are grouped together. Dev-dependency and GitHub Actions updates merge automatically once CI passes.
- Major updates get their own pull request and are never merged automatically.
- Gradle, the Android Gradle plugin and Kotlin are left out. They follow the Flutter version, which only supports up to certain versions of each.

### Manual steps for the repo owner
1. Create the GitHub repo and push.
2. Install the **Renovate** GitHub App on the repo.
3. Add a token secret for release-please, either a personal access token or a GitHub App token. Pull requests opened with the default `GITHUB_TOKEN` don't trigger CI, so release PRs would never be checked.
4. Add the Android signing secrets:
   - Dev: `ANDROID_DEV_KEYSTORE_BASE64`, `ANDROID_DEV_KEYSTORE_PASSWORD`, `ANDROID_DEV_KEY_ALIAS`, `ANDROID_DEV_KEY_PASSWORD`
   - Release: the same four names with `RELEASE` in place of `DEV`, in the environment `release`, which only `master` can use

   README.md has the `keytool` command that creates both keystores. Keep the release keystore backed up: if it's lost, store builds can no longer be updated.
5. Later: an Apple Developer account and its secrets, for installable iOS builds (TestFlight) and signed, notarized macOS builds.

## 6. CLAUDE.md

CLAUDE.md is created during setup and updated at the end of every phase. It covers:
- What the project is and its layer rules
- Commands: run, test, update goldens, analyze, format, build
- How levels are generated and the rule that all randomness takes a seed
- What tests are expected and the coverage threshold
- Conventional Commits
- **Never run `git commit` or `git push`**

## 7. Phases

1. ✅ **Setup:** `flutter create --org ch.joshuahemmings --platforms android,ios,web,windows,macos,linux gradoku`, `git init` (no commits), `very_good_analysis`, CLAUDE.md.
2. ✅ **Layout:** A · Zen Canvas chosen.
3. ✅ **Domain:** colour math, palette, catalog, board, shuffler, scoring, all with unit tests.
4. ✅ **UI:** game screen, win overlay, level sheet and side panel, theme. Widget and golden tests.
5. ✅ **Persistence and settings:** repositories, controllers, settings sheet, integration test.
6. ✅ **CI/CD:**
   - `ci.yml` with the dev-release job, plus `dev-release-cleanup.yml`
   - The Android `dev` Gradle property and signing setup, and the `keytool` commands
   - Bundling the Windows Visual C++ runtime DLLs
   - Release-please and Renovate
   - Check the workflows with `actionlint`
7. ✅ **Final check:** format, analyze, full test suite with coverage, local builds for the host platform. Update CLAUDE.md.

All changes are left uncommitted for review.
