# Syncing and leaderboard with Firebase

Signing in is optional. It syncs progress between devices and opens the leaderboard. Firebase Authentication handles the accounts. Cloud Firestore holds one document per player in `players`, and one in `leaderboard` for those who joined. There is no server code.

The scores come from the app, so the rules can only refuse impossible ones. Someone with a modified app could still claim every star. Preventing that would need a server that checks each solution. To remove such an entry, delete its document in the Firebase console.

**Publish the rules before releasing an app that needs them.** Without the leaderboard rules, the leaderboard and deleting an account both fail.

Development builds use the project `gradokue-dev` and releases use `gradoku-8c1e5`. Only Android is supported so far.

| File | Purpose |
| --- | --- |
| `firestore.rules` | Who may read and write what. This is what protects the data. |
| `firestore.indexes.json` | Turns off indexing of the results, which nothing searches. |
| `public/delete-account.html` | Account deletion without the app, which Google Play requires. |
| `test/` | Tests for the rules. `npm ci && npm test`, with Node 26 and Java 25. |

## Setting up a project

Do this twice, so that testing never touches players' data: once for development and once for releases.

| | Development | Release |
| --- | --- | --- |
| Android package | `ch.joshuahemmings.gradoku.dev` | `ch.joshuahemmings.gradoku` |
| SHA-1 of our key | `81:73:7F:01:B3:7C:C9:70:46:4A:14:89:BD:28:96:94:51:18:AF:5C` | `29:99:76:A2:83:D5:C1:AE:DB:0D:09:F2:02:17:4E:EA:B9:2E:E6:07` |
| Goes into | `devFirebase` | `releaseFirebase` |

1. In the [Firebase console](https://console.firebase.google.com), create a project. Google Analytics isn't needed.
2. **Authentication → Sign-in method:** turn on Google. Set the public name to Gradoku.
3. **Firestore Database:** create a database in production mode. Choose the location with care, because it can't be changed later. `europe-west6` is Zürich.
4. **Project settings → Your apps:** add an Android app with the package and SHA-1 above. Skip the steps about `google-services.json`; the app doesn't use it.
5. **Release only:** also add the SHA-1 of the *app signing key* that Google Play uses. It is in the Play Console under App integrity. Without it, signing in fails in the version from Google Play and nowhere else.
6. Fill in [`firebase_config.dart`](../lib/src/data/firebase/firebase_config.dart). The values are in the project settings and are not secret:

   ```dart
   const FirebaseConfig? devFirebase = FirebaseConfig(
     options: FirebaseOptions(
       apiKey: '…', // Web API key
       appId: '1:…:android:…', // App ID of the Android app
       messagingSenderId: '…', // Project number
       projectId: '…',
     ),
     // Authentication → Google → Web SDK configuration → Web client ID
     googleClientId: '….apps.googleusercontent.com',
   );
   ```

7. Publish the rules and the deletion page from this folder:

   ```sh
   npm ci
   npx firebase login
   npm run deploy -- --project <project id>
   ```

The deletion page is then at `https://<project id>.web.app/delete-account`. Enter the release one in the Play Console, under Data safety.

`flutter run` uses the development project with the package of the released app. To sign in there too, add a second Android app to that project with the package `ch.joshuahemmings.gradoku` and the SHA-1 of your computer's debug key.

## Protecting a project

- **Delete protection** for the database is on in both projects. For a new one: `npx firebase firestore:databases:update "(default)" --delete-protection ENABLED --project <project id>`.
- **API keys:** in the [Google Cloud console](https://console.cloud.google.com/apis/credentials), limit the Android key to the app's package and every SHA-1 it is signed with, and the browser key to `<project id>.web.app` and `<project id>.firebaseapp.com`. The keys are public, so this only stops casual misuse. Try signing in afterwards.
- **App Check** would refuse requests that don't come from the real app. It isn't set up yet. It needs the app to be on Google Play, and enforcing it also locks out older versions and the deletion page until that has a reCAPTCHA key.

`overrides` in `package.json` replaces an old `glob` that `firebase-tools` depends on and that has known vulnerabilities. Remove it once `firebase-tools` no longer needs it.

## If signing in does nothing

Google reports a wrong SHA-1, package or client ID as if the player had closed the dialog. Check those three first.
