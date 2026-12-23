import 'package:firebase_core/firebase_core.dart';
import 'package:gradoku/src/build_info.dart';

/// Which Firebase project the app talks to.
///
/// None of this is secret: it ships inside the app, and the security rules
/// protect the data. Never put a service account key here.
class FirebaseConfig {
  const new({required this.options, required this.googleClientId});

  final FirebaseOptions options;

  /// The OAuth client id of the project's *web* app, even on Android.
  final String googleClientId;
}

/// TEST
const FirebaseConfig devFirebase = FirebaseConfig(
  options: FirebaseOptions(
    apiKey: 'AIzaSyBCLxJlHUcuHLDQg3oKc2oviJieDnWttWs',
    appId: '1:771992526061:android:b8124c046f5fbc77de00e4',
    messagingSenderId: '771992526061',
    projectId: 'gradokue-dev',
  ),
  googleClientId:
      '771992526061-r4ei3grid3u5e125r5ofepv2srcbhbr4'
      '.apps.googleusercontent.com',
);

/// PROD
const FirebaseConfig releaseFirebase = FirebaseConfig(
  options: FirebaseOptions(
    apiKey: 'AIzaSyDZP7iuwizFejGD15kws6Z3t48re3LCUVY',
    appId: '1:310777724395:android:ebcf850b4f095321f8adae',
    messagingSenderId: '310777724395',
    projectId: 'gradoku-8c1e5',
  ),
  googleClientId:
      '310777724395-abgl06phtdal3je6hcugq1sf8428hkke'
      '.apps.googleusercontent.com',
);

/// Null turns syncing off and hides it from the settings.
FirebaseConfig? firebaseConfigFor(BuildInfo info) =>
    info.channel == 'release' ? releaseFirebase : devFirebase;
