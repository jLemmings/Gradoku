# Gradoku

A calm colour-sorting puzzle. Each level is a smooth colour gradient cut into tiles and shuffled; swap them back into order. There are 1000 levels, from 4 × 4 up to 14 × 18, and the colours get closer together along the way.

![Gradoku on a desktop, with the level list beside the board](test/golden/images/desktop.png)

Runs on Android, Windows, macOS, Linux, iOS and the web.

## Install a test build

Every branch, `master` included, has its own pre-release on the [Releases page](https://github.com/jLemmings/Gradoku/releases), named `Dev · <branch> · <newest version>`. Each push adds an APK to it, such as `gradoku-master-0.1.0-dev.12.apk`, and earlier versions stay there. Open the page on your phone and tap the APK. A branch's pre-release is deleted with the branch.

Android won't install an older build over a newer one. To go back to an older branch, uninstall Gradoku Dev first.

## Publish on Google Play

Merging a release pull request attaches an `.aab` file to the new release. Upload that one to the Play Console; the APK is for installing by hand. The listing text, images and form answers are in [docs/store](docs/store/README.md), and the privacy policy is [PRIVACY.md](PRIVACY.md).

## Sync

Players can sign in with Google to have the same progress on all their devices. It is optional, Android only for now, and off until a Firebase project is connected. See [firebase/README.md](firebase/README.md).

## Develop

You need the Flutter version pinned in `pubspec.yaml`.

```sh
flutter pub get
flutter run                 # add -d windows, -d chrome, ...
flutter test                # unit and widget tests
flutter analyze
```

[CLAUDE.md](CLAUDE.md) explains the architecture, the golden tests and the conventions. [PLAN.md](PLAN.md) has the design decisions.
