import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/leaderboard_repository.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';

/// The leaderboard, and the player's own place on it.
///
/// Being on it is optional, even for players who sign in. Once someone has
/// joined, every sync also updates their score there.
class LeaderboardController extends ChangeNotifier {
  new({required this._repository, required this._sync, required this._progress})
    : _accountId = _sync.account?.id {
    _sync.addListener(_onSync);
  }

  /// How many players are listed. Firebase bills each one, every time.
  static const size = 50;

  /// Players below this rank only learn that they are. The security rules
  /// don't allow counting any further.
  static const lowestRank = 1000;

  final LeaderboardRepository _repository;
  final SyncController _sync;
  final ProgressController _progress;

  String? _accountId;
  List<LeaderboardEntry>? _players;
  LeaderboardEntry? _own;
  int? _rank;

  /// Whether it is known if the player has joined.
  bool _isChecked = false;
  bool _isBusy = false;
  bool _hasFailed = false;
  Future<void>? _updating;

  /// The best players. Null until they are loaded.
  List<LeaderboardEntry>? get players => _players;

  /// The player's own entry, or null if they haven't joined.
  LeaderboardEntry? get own => _own;

  /// The player's own rank, or null if they haven't joined. Anything above
  /// [lowestRank] means below it.
  int? get rank => _rank;
  bool get isBusy => _isBusy;

  /// Whether the last thing the player asked for didn't work.
  bool get hasFailed => _hasFailed;

  /// Rank of one of the [players]. Those with the same number of stars share
  /// one.
  int rankOf(LeaderboardEntry player) =>
      1 + _players!.indexWhere((p) => p.score.stars == player.score.stars);

  @override
  void dispose() {
    _sync.removeListener(_onSync);
    super.dispose();
  }

  /// Loads the current leaderboard.
  Future<void> load() => _run((id) async {});

  /// Joins as [name], or changes the name.
  Future<void> join(PlayerName name) => _run((id) async {
    // The rules want the progress to be saved first.
    if (!_isSynced) throw const SyncException('The progress is not synced');
    final entry = LeaderboardEntry(id: id, name: name, score: _score);
    await _repository.save(entry);
    if (_accountId == id) _own = entry;
  });

  /// Removes the player from the leaderboard.
  Future<void> leave() => _run((id) async {
    await _repository.remove(id);
    if (_accountId == id) _own = null;
  });

  Score get _score =>
      (stars: _progress.totalStars, solved: _progress.solvedCount);

  /// Whether the progress on this device is all of the account's progress.
  bool get _isSynced =>
      _sync.status == SyncStatus.synced && _progress.value.owner == _accountId;

  Future<void> _run(Future<void> Function(String id) action) async {
    final id = _accountId;
    if (id == null || _isBusy) return;
    _isBusy = true;
    _hasFailed = false;
    notifyListeners();
    var failed = false;
    try {
      await _sync.sync();
      await _update();
      await action(id);
      await _fetch(id);
    } on SyncException catch (e) {
      debugPrint('$e');
      failed = true;
    }
    // Someone else may have signed in, for whom none of this counts.
    if (_accountId != id) return;
    _isBusy = false;
    _hasFailed = failed;
    notifyListeners();
  }

  Future<void> _fetch(String id) async {
    final players = await _repository.top(size);
    final stars = _own?.score.stars;
    int? rank;
    if (stars != null) {
      final above = players.where((p) => p.score.stars > stars).length;
      rank =
          1 +
          (above < size
              ? above
              : await _repository.countAbove(stars, limit: lowestRank));
    }
    if (_accountId != id) return;
    _players = players;
    _rank = rank;
  }

  /// Sends the current score if the player has joined, and finds out whether
  /// they have.
  Future<void> _update() =>
      _updating ??= _sendScore().whenComplete(() => _updating = null);

  Future<void> _sendScore() async {
    final id = _accountId;
    if (id == null) return;
    final own = await _repository.update(id, _isSynced ? _score : null);
    if (_accountId != id) return;
    _own = own;
    _isChecked = true;
  }

  void _onSync() {
    final id = _sync.account?.id;
    if (id != _accountId) {
      _accountId = id;
      _players = null;
      _own = null;
      _rank = null;
      _isChecked = false;
      _isBusy = false;
      _hasFailed = false;
      _updating = null;
      notifyListeners();
    }
    // Most players haven't joined or have nothing new, which costs nothing.
    if (_isSynced && (!_isChecked || (_own != null && _own!.score != _score))) {
      unawaited(_updateQuietly());
    }
  }

  Future<void> _updateQuietly() async {
    try {
      await _update();
    } on SyncException catch (e) {
      // The next sync tries again.
      debugPrint('$e');
    }
  }
}
