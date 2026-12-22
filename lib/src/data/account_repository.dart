/// The account the player signed in with.
class Account {
  const new({required this.id, required this.email});

  final String id;
  final String email;
}

/// Something about the account or its saved progress didn't work, such as
/// being offline.
class SyncException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'SyncException: $message';
}

/// Signs the player in and out. Every method throws a [SyncException] if it
/// fails.
abstract interface class AccountRepository {
  /// The signed-in account. It is remembered between launches.
  Account? get current;

  /// Fires when the account is no longer signed in, for example because it was
  /// deleted on another device.
  Stream<void> get signedOut;

  /// Returns null if the player changes their mind.
  Future<Account?> signIn();

  Future<void> signOut();

  /// Asks the player to sign in to the same account again, which is needed
  /// before deleting it. Returns false if they change their mind.
  Future<bool> confirmIdentity();

  /// Checks with the server that the account still exists.
  Future<void> verify();

  /// Deletes the account itself, but not the progress saved for it.
  Future<void> delete();
}
