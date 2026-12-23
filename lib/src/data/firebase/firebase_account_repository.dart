import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:gradoku/src/data/account_repository.dart';

/// Signs in to Firebase with a Google account.
class FirebaseAccountRepository implements AccountRepository {
  new({
    required this._auth,
    required this._google,
    required this._googleClientId,
  });

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final String _googleClientId;

  late final Future<void> _googleReady = _google.initialize(
    serverClientId: _googleClientId,
  );

  @override
  Account? get current => _accountOf(_auth.currentUser);

  @override
  Stream<void> get signedOut =>
      _auth.authStateChanges().where((user) => user == null);

  @override
  Future<Account?> signIn() => _guard(() async {
    final credential = await _askForCredential();
    if (credential == null) return null;
    final result = await _auth.signInWithCredential(credential);
    return _accountOf(result.user);
  });

  @override
  Future<void> signOut() => _guard(() async {
    await _auth.signOut();
    // Otherwise the next sign-in would pick the same account without asking.
    await _googleReady;
    await _google.signOut();
  });

  @override
  Future<bool> confirmIdentity() => _guard(() async {
    final credential = await _askForCredential();
    if (credential == null) return false;
    await _auth.currentUser!.reauthenticateWithCredential(credential);
    return true;
  });

  @override
  Future<void> verify() =>
      _guard(() async => await _auth.currentUser!.getIdToken(true));

  @override
  Future<void> delete() => _guard(() async {
    await _auth.currentUser!.delete();
    await _googleReady;
    await _google.signOut();
  });

  /// Null if the player closes Google's dialog.
  Future<AuthCredential?> _askForCredential() async {
    await _googleReady;
    try {
      final account = await _google.authenticate();
      return GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  static Account? _accountOf(User? user) =>
      user == null ? null : Account(id: user.uid, email: user.email ?? '');

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw SyncException('${e.code}: ${e.message}');
    } on GoogleSignInException catch (e) {
      throw SyncException('${e.code.name}: ${e.description}');
    }
  }
}
