import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/cloud_progress_repository.dart';
import 'package:gradoku/src/data/progress.dart';

/// Keeps each account's progress in the document `players/<account id>`.
///
/// `firebase/firestore.rules` checks who may use it and which fields it has.
class FirestoreProgressRepository implements CloudProgressRepository {
  new(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _document(String accountId) =>
      _firestore.collection('players').doc(accountId);

  @override
  Future<Progress> sync(
    String accountId,
    Progress local, {
    required Future<void> Function() beforeCreating,
  }) => _guard(
    // A transaction, so two devices can't overwrite each other's results.
    () => _firestore.runTransaction((transaction) async {
      final document = _document(accountId);
      final saved = (await transaction.get(document)).data();
      if (saved == null) await beforeCreating();
      final remote = saved == null ? const Progress() : _decode(saved);
      // Progress that isn't this account's yet is added to it. Its resets say
      // nothing about the account.
      final merged = saved != null && local.owner == accountId
          ? remote.merge(local)
          : remote.join(local);
      if (saved == null || !merged.hasSameResults(remote)) {
        transaction.set(document, {
          'results': Progress.resultsToJson(merged.results),
          'resets': merged.resets,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      return merged;
    }),
  );

  @override
  Future<void> delete(String accountId) =>
      _guard(() => _document(accountId).delete());

  static Progress _decode(Map<String, dynamic> saved) => Progress(
    results: Progress.resultsFromJson(saved['results'] as Map<String, dynamic>),
    resets: saved['resets'] as int,
  );

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw SyncException('${e.code}: ${e.message}');
    } on FormatException catch (e) {
      throw SyncException('Unreadable progress: $e');
      // Data of the wrong shape fails its casts. Never overwrite it.
      // ignore: avoid_catching_errors
    } on TypeError catch (e) {
      throw SyncException('Unreadable progress: $e');
    }
  }
}
