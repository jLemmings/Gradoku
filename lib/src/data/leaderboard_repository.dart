import 'package:flutter/foundation.dart';
import 'package:gradoku/src/data/player_name.dart';

/// What the leaderboard counts.
typedef Score = ({int stars, int solved});

/// One player on the leaderboard.
@immutable
class LeaderboardEntry {
  const new({required this.id, required this.name, required this.score});

  /// Id of the player's account.
  final String id;
  final PlayerName name;
  final Score score;
}

/// The leaderboard, which only holds players who chose to join it.
///
/// Every method throws a `SyncException` if it fails.
abstract interface class LeaderboardRepository {
  /// The best players, most stars first.
  Future<List<LeaderboardEntry>> top(int count);

  /// How many players have more than [stars]. Stops counting at [limit].
  Future<int> countAbove(int stars, {required int limit});

  /// Puts the player on the leaderboard, or changes their name.
  Future<void> save(LeaderboardEntry entry);

  /// Updates the score and returns the entry. Returns null and changes nothing
  /// if the player isn't on the leaderboard.
  ///
  /// Without a [score] it only looks the player up.
  Future<LeaderboardEntry?> update(String accountId, Score? score);

  Future<void> remove(String accountId);
}
