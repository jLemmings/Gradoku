import 'dart:async';

import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/cloud_progress_repository.dart';
import 'package:gradoku/src/data/leaderboard_repository.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/progress_repository.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/data/settings_repository.dart';

class FakeProgressRepository implements ProgressRepository {
  new([this.saved = const Progress()]);

  Progress saved;

  @override
  Future<Progress> load() async => saved;

  @override
  Future<void> save(Progress progress) async => saved = progress;
}

class FakeSettingsRepository implements SettingsRepository {
  new([this.saved = const Settings()]);

  Settings saved;

  @override
  Future<Settings> load() async => saved;

  @override
  Future<void> save(Settings settings) async => saved = settings;
}

const ann = Account(id: 'ann', email: 'ann@example.com');
const bob = Account(id: 'bob', email: 'bob@example.com');

class FakeAccounts implements AccountRepository {
  new({this.current, this.next = ann});

  @override
  Account? current;

  /// Who signs in or confirms next. Null means they change their mind.
  Account? next;

  /// Fails every call, like a missing connection.
  bool offline = false;

  /// Whether the account was deleted elsewhere.
  bool deleted = false;

  final _signedOut = StreamController<void>.broadcast(sync: true);

  void _connect() {
    if (offline) throw const SyncException('offline');
  }

  void endSession() {
    current = null;
    _signedOut.add(null);
  }

  @override
  Stream<void> get signedOut => _signedOut.stream;

  @override
  Future<Account?> signIn() async {
    _connect();
    return current = next;
  }

  @override
  Future<void> signOut() async {
    _connect();
    endSession();
  }

  @override
  Future<bool> confirmIdentity() async {
    _connect();
    return next != null;
  }

  @override
  Future<void> verify() async {
    _connect();
    if (deleted) {
      endSession();
      throw const SyncException('deleted');
    }
  }

  @override
  Future<void> delete() async {
    _connect();
    endSession();
  }
}

/// Keeps progress in memory. The merging is the real thing.
class FakeCloud implements CloudProgressRepository {
  final saved = <String, Progress>{};
  bool offline = false;
  int syncs = 0;

  /// Completes before each sync does.
  Future<void> Function()? whileSyncing;

  @override
  Future<Progress> sync(
    String accountId,
    Progress local, {
    required Future<void> Function() beforeCreating,
  }) async {
    syncs++;
    await whileSyncing?.call();
    if (offline) throw const SyncException('offline');
    final remote = saved[accountId];
    if (remote == null) await beforeCreating();
    return saved[accountId] = local.owner == accountId && remote != null
        ? remote.merge(local)
        : (remote ?? const Progress()).join(local);
  }

  @override
  Future<void> delete(String accountId) async {
    if (offline) throw const SyncException('offline');
    saved.remove(accountId);
  }
}

/// Keeps the leaderboard in memory.
class FakeLeaderboard implements LeaderboardRepository {
  new([Iterable<LeaderboardEntry> entries = const []])
    : saved = {for (final entry in entries) entry.id: entry};

  final Map<String, LeaderboardEntry> saved;
  bool offline = false;
  int updates = 0;

  /// Completes before each update does.
  Future<void> Function()? whileUpdating;

  void _connect() {
    if (offline) throw const SyncException('offline');
  }

  @override
  Future<List<LeaderboardEntry>> top(int count) async {
    _connect();
    final sorted = saved.values.toList()
      ..sort((a, b) => b.score.stars - a.score.stars);
    return sorted.take(count).toList();
  }

  @override
  Future<int> countAbove(int stars, {required int limit}) async {
    _connect();
    final above = saved.values.where((entry) => entry.score.stars > stars);
    return above.take(limit).length;
  }

  @override
  Future<void> save(LeaderboardEntry entry) async {
    _connect();
    saved[entry.id] = entry;
  }

  @override
  Future<LeaderboardEntry?> update(String accountId, Score? score) async {
    updates++;
    await whileUpdating?.call();
    _connect();
    final entry = saved[accountId];
    if (entry == null || score == null) return entry;
    return saved[accountId] = LeaderboardEntry(
      id: accountId,
      name: entry.name,
      score: score,
    );
  }

  @override
  Future<void> remove(String accountId) async {
    _connect();
    saved.remove(accountId);
  }
}

/// Someone on the leaderboard with [stars] from as few levels as possible.
LeaderboardEntry entryOf(String id, int stars, {int color = 0, int? animal}) =>
    LeaderboardEntry(
      id: id,
      name: PlayerName(color: color, animal: animal ?? 0),
      score: (stars: stars, solved: (stars / 3).ceil()),
    );

/// Progress with the first [count] levels solved.
Progress solvedUpTo(int count, {int stars = 3, int moves = 20}) => Progress(
  currentLevel: count,
  results: {
    for (var i = 0; i < count; i++) i: LevelResult(stars: stars, moves: moves),
  },
);
