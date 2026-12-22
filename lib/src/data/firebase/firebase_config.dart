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

/// Used by dev and local builds. See firebase/README.md.
const FirebaseConfig? devFirebase = null;

/// Used by released builds.
const FirebaseConfig? releaseFirebase = null;

/// Null turns syncing off and hides it from the settings.
FirebaseConfig? firebaseConfigFor(BuildInfo info) =>
    info.channel == 'release' ? releaseFirebase : devFirebase;
