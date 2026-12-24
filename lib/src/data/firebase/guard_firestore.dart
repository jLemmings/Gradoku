import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gradoku/src/data/account_repository.dart';

/// Runs [action] and turns whatever can go wrong into a [SyncException].
Future<T> guardFirestore<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (e) {
    throw SyncException('${e.code}: ${e.message}');
  } on FormatException catch (e) {
    throw SyncException('Unreadable data: $e');
    // Data of the wrong shape fails its casts. Never overwrite it.
    // ignore: avoid_catching_errors
  } on TypeError catch (e) {
    throw SyncException('Unreadable data: $e');
  }
}
