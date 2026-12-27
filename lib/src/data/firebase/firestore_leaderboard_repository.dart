import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gradoku/src/data/firebase/guard_firestore.dart';
import 'package:gradoku/src/data/leaderboard_repository.dart';
import 'package:gradoku/src/data/player_name.dart';

/// Keeps each player who joined in the document `leaderboard/<account id>`.
///
/// `firebase/firestore.rules` checks who may use it and which fields it has.
/// Everything here fails when offline and never waits for a connection.
class FirestoreLeaderboardRepository implements LeaderboardRepository {
  new(this._firestore);

  final FirebaseFirestore _firestore;

  /// Also used by `FirestoreProgressRepository`, which deletes the whole
  /// account.
  static const collection = 'leaderboard';

  CollectionReference<Map<String, dynamic>> get _players =>
      _firestore.collection(collection);

  @override
  Future<List<LeaderboardEntry>> top(int count) => guardFirestore(() async {
    final found = await _players
        .orderBy('stars', descending: true)
        .limit(count)
        .get(const GetOptions(source: Source.server));
    return [for (final player in found.docs) _decode(player.id, player.data())];
  });

  @override
  Future<int> countAbove(int stars, {required int limit}) =>
      guardFirestore(() async {
        final found = await _players
            .where('stars', isGreaterThan: stars)
            .limit(limit)
            .count()
            .get();
        return found.count!;
      });

  // The writes are transactions because plain ones wait for a connection.

  @override
  Future<void> save(LeaderboardEntry entry) => guardFirestore(
    () => _firestore.runTransaction(
      (transaction) async => transaction.set(_players.doc(entry.id), {
        'color': entry.name.color,
        'animal': entry.name.animal,
        'stars': entry.score.stars,
        'solved': entry.score.solved,
      }),
    ),
  );

  @override
  Future<LeaderboardEntry?> update(String accountId, Score? score) =>
      guardFirestore(
        () => _firestore.runTransaction((transaction) async {
          final document = _players.doc(accountId);
          final saved = (await transaction.get(document)).data();
          if (saved == null) return null;
          final entry = _decode(accountId, saved);
          if (score == null || score == entry.score) return entry;
          transaction.update(document, {
            'stars': score.stars,
            'solved': score.solved,
          });
          return LeaderboardEntry(
            id: accountId,
            name: entry.name,
            score: score,
          );
        }),
      );

  @override
  Future<void> remove(String accountId) => guardFirestore(
    () => _firestore.runTransaction(
      (transaction) async => transaction.delete(_players.doc(accountId)),
    ),
  );

  static LeaderboardEntry _decode(String id, Map<String, dynamic> saved) =>
      LeaderboardEntry(
        id: id,
        name: PlayerName(
          color: saved['color'] as int,
          animal: saved['animal'] as int,
        ),
        score: (stars: saved['stars'] as int, solved: saved['solved'] as int),
      );
}
