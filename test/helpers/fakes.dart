import 'dart:async';

import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/cloud_progress_repository.dart';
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

/// Progress with the first [count] levels solved.
Progress solvedUpTo(int count, {int stars = 3, int moves = 20}) => Progress(
  currentLevel: count,
  results: {
    for (var i = 0; i < count; i++) i: LevelResult(stars: stars, moves: moves),
  },
);
