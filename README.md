# Gradoku

A calm colour-sorting puzzle. Each level is a smooth colour gradient cut into tiles and shuffled; swap them back into order. There are 120 levels, from 4 × 4 up to 12 × 12.

![Gradoku on a desktop, with the level list beside the board](test/golden/images/desktop.png)

Runs on Android, Windows, macOS, Linux, iOS and the web.

## Install a test build

Every branch, `master` included, has its own pre-release on the [Releases page](https://github.com/jLemmings/Gradoku/releases), named `Dev · <branch> · <newest version>`. Each push adds an APK to it, such as `gradoku-master-0.1.0-dev.12.apk`, and earlier versions stay there. Open the page on your phone and tap the APK. A branch's pre-release is deleted with the branch.

Android won't install an older build over a newer one. To go back to an older branch, uninstall Gradoku Dev first.

## Develop

You need the Flutter version pinned in `pubspec.yaml`.

```sh
flutter pub get
flutter run                 # add -d windows, -d chrome, ...
flutter test                # unit and widget tests
flutter analyze
```

[CLAUDE.md](CLAUDE.md) explains the architecture, the golden tests and the conventions. [PLAN.md](PLAN.md) has the design decisions.

## Set up the GitHub repository

1. **Renovate:** install the [Renovate GitHub App](https://github.com/apps/renovate) for the repository.
2. **Release pull requests:** create a fine-grained personal access token for this repository with read and write access to Contents, Issues and Pull requests. Save it as the secret `RELEASE_PLEASE_TOKEN`. Without it, CI doesn't run on release pull requests, and you have to turn on *Settings → Actions → General → Allow GitHub Actions to create and approve pull requests*.
3. **Android signing:** create two keystores, one for dev builds and one for releases. `keytool` comes with any JDK, including the one in Android Studio (`jbr/bin`). In Git Bash:

   ```sh
   keytool -genkeypair -v -keystore gradoku-dev.jks -alias gradoku -keyalg RSA -keysize 4096 -validity 10000
   base64 -w0 gradoku-dev.jks
   ```

   Repeat with `gradoku-release.jks`, then add these secrets:

   | Dev builds | Releases | Value |
   | --- | --- | --- |
   | `ANDROID_DEV_KEYSTORE_BASE64` | `ANDROID_RELEASE_KEYSTORE_BASE64` | Output of `base64` |
   | `ANDROID_DEV_KEYSTORE_PASSWORD` | `ANDROID_RELEASE_KEYSTORE_PASSWORD` | Keystore password |
   | `ANDROID_DEV_KEY_ALIAS` | `ANDROID_RELEASE_KEY_ALIAS` | `gradoku` |
   | `ANDROID_DEV_KEY_PASSWORD` | `ANDROID_RELEASE_KEY_PASSWORD` | Same as the keystore password |

   **Back up the release keystore and its password.** If they are lost, installed apps can't be updated any more.

The build fails if the secrets are missing or an APK is signed with any other key. If you ever replace a key, update its SHA-256 fingerprint in `build.yml` too.

## Build for more platforms

CI builds only Android for now. To add others, set the repository variable `EXTRA_PLATFORMS` to any of `linux windows apple web`:

```sh
gh variable set EXTRA_PLATFORMS --body "linux windows"
```

`apple` covers macOS and iOS, and can wait a long time for a free macOS runner.

## Release

Merge the pull request that release-please keeps open. It sets the version, updates `CHANGELOG.md`, creates the GitHub release and attaches the APK. The version comes from the commit messages, which follow [Conventional Commits](https://www.conventionalcommits.org).

If a release is missing its files, build it again:

```sh
gh workflow run release-please.yml -f tag=v0.1.0
```
