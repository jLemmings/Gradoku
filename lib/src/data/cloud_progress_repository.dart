import 'package:gradoku/src/data/progress.dart';

/// Stores one copy of the progress for each account.
///
/// Both methods throw a `SyncException` if they fail.
abstract interface class CloudProgressRepository {
  /// Combines [local] with the saved copy, saves the outcome and returns it.
  ///
  /// Calls [beforeCreating] first if nothing is saved for the account yet.
  Future<Progress> sync(
    String accountId,
    Progress local, {
    required Future<void> Function() beforeCreating,
  });

  /// Deletes everything saved for the account, including its place on the
  /// leaderboard.
  Future<void> delete(String accountId);
}
