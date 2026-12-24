import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:gradoku/src/data/firebase/firebase_account_repository.dart';
import 'package:gradoku/src/data/firebase/firebase_config.dart';
import 'package:gradoku/src/data/firebase/firestore_leaderboard_repository.dart';
import 'package:gradoku/src/data/firebase/firestore_progress_repository.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';

/// Everything that needs an account.
typedef Online = ({SyncController sync, LeaderboardController leaderboard});

/// Sets up syncing and the leaderboard, or returns null where they aren't
/// available.
///
/// Only Android is set up in Firebase so far.
Future<Online?> connectSync(
  ProgressController progress,
  FirebaseConfig? config,
) async {
  if (config == null) return null;
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    await Firebase.initializeApp(options: config.options);
  } on Exception catch (e) {
    // The game must start without it.
    debugPrint('Syncing is unavailable: $e');
    return null;
  }
  // The app keeps its own copy, so Firestore doesn't need another.
  final firestore = FirebaseFirestore.instance
    ..settings = const Settings(persistenceEnabled: false);
  final sync = SyncController(
    accounts: FirebaseAccountRepository(
      auth: FirebaseAuth.instance,
      google: GoogleSignIn.instance,
      googleClientId: config.googleClientId,
    ),
    cloud: FirestoreProgressRepository(firestore),
    progress: progress,
  );
  return (
    sync: sync,
    leaderboard: LeaderboardController(
      repository: FirestoreLeaderboardRepository(firestore),
      sync: sync,
      progress: progress,
    ),
  );
}
