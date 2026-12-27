import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';

import '../helpers/fakes.dart';

void main() {
  const otter = PlayerName(color: 8, animal: 26);
  const wolf = PlayerName(color: 1, animal: 39);

  late FakeAccounts accounts;
  late FakeCloud cloud;
  late FakeLeaderboard saved;
  late ProgressController progress;
  late SyncController sync;
  late LeaderboardController leaderboard;

  void start({Progress local = const Progress(), bool signedIn = true}) {
    accounts = FakeAccounts(current: signedIn ? ann : null);
    cloud = FakeCloud();
    progress = ProgressController(FakeProgressRepository(), local);
    sync = SyncController(accounts: accounts, cloud: cloud, progress: progress);
    leaderboard = LeaderboardController(
      repository: saved,
      sync: sync,
      progress: progress,
    );
    addTearDown(leaderboard.dispose);
    addTearDown(sync.dispose);
  }

  setUp(() => saved = FakeLeaderboard());

  Future<void> signIn() => sync.signIn(askAboutOther: (_) async => null);

  test('does nothing while signed out', () async {
    start(signedIn: false);
    await leaderboard.load();
    await leaderboard.join(otter);
    expect(saved.saved, isEmpty);
    expect(leaderboard.players, isNull);
    expect(leaderboard.isBusy, isFalse);
  });

  test('signing in and playing does not join by itself', () async {
    start(local: solvedUpTo(3), signedIn: false);
    await signIn();
    await leaderboard.load();
    expect(leaderboard.players, isEmpty);
    expect(leaderboard.own, isNull);
    expect(leaderboard.rank, isNull);
    expect(saved.saved, isEmpty);
  });

  test('joining, changing the name and leaving', () async {
    saved = FakeLeaderboard([entryOf('bob', 30)]);
    start(local: solvedUpTo(3, stars: 2));
    await leaderboard.join(otter);
    expect(leaderboard.hasFailed, isFalse);
    expect(leaderboard.rank, 2);
    expect(leaderboard.own!.name, otter);
    expect(saved.saved['ann']!.score, (stars: 6, solved: 3));

    await leaderboard.join(wolf);
    expect(saved.saved['ann']!.name, wolf);

    await leaderboard.leave();
    expect(leaderboard.own, isNull);
    expect(leaderboard.rank, isNull);
    expect(saved.saved.keys, ['bob']);
    expect(leaderboard.players, hasLength(1));
  });

  test('the score includes progress from other devices', () async {
    start(local: solvedUpTo(1));
    cloud.saved['ann'] = solvedUpTo(5);
    await leaderboard.join(otter);
    expect(saved.saved['ann']!.score, (stars: 15, solved: 5));
  });

  test('the same number of stars gives the same rank', () async {
    saved = FakeLeaderboard([
      entryOf('bob', 30),
      entryOf('cat', 9),
      entryOf('dan', 3),
    ]);
    start(local: solvedUpTo(3));
    await leaderboard.join(otter);
    expect(leaderboard.rank, 2);
    expect(leaderboard.players!.map(leaderboard.rankOf), [1, 2, 2, 4]);
  });

  test('players below the list still learn their rank', () async {
    saved = FakeLeaderboard([
      for (var i = 0; i < 80; i++) entryOf('$i', 100 + i),
    ]);
    start(local: solvedUpTo(1));
    await leaderboard.join(otter);
    expect(leaderboard.players, hasLength(LeaderboardController.size));
    expect(leaderboard.rank, 81);
  });

  test('counting stops at the lowest rank', () async {
    saved = FakeLeaderboard([
      for (var i = 0; i < 1200; i++) entryOf('$i', 100 + i),
    ]);
    start(local: solvedUpTo(1));
    await leaderboard.join(otter);
    expect(leaderboard.rank, LeaderboardController.lowestRank + 1);
  });

  test('every sync updates the score of players who joined', () {
    fakeAsync((async) {
      saved = FakeLeaderboard([entryOf('ann', 0, color: 5)]);
      start();
      progress.recordSolved(0, moves: 4, stars: 3);
      async.elapse(const Duration(seconds: 3));
      expect(saved.saved['ann']!.score, (stars: 3, solved: 1));
      expect(saved.saved['ann']!.name.color, 5);

      saved.offline = true;
      progress.recordSolved(1, moves: 4, stars: 2);
      async.elapse(const Duration(seconds: 3));
      expect(saved.saved['ann']!.score.stars, 3);
      saved.offline = false;
      unawaited(sync.sync());
      async.flushMicrotasks();
      expect(saved.saved['ann']!.score, (stars: 5, solved: 2));

      progress.reset(everywhere: true);
      async.elapse(const Duration(seconds: 3));
      expect(saved.saved['ann']!.score, (stars: 0, solved: 0));
    });
  });

  test('asks only once about players who have not joined', () async {
    start(local: solvedUpTo(1));
    await sync.sync();
    await sync.sync();
    await sync.sync();
    expect(saved.updates, 1);
  });

  test('failures are reported and keep what was there', () async {
    start(local: solvedUpTo(1));
    await leaderboard.join(otter);
    saved.offline = true;
    await leaderboard.load();
    expect(leaderboard.hasFailed, isTrue);
    expect(leaderboard.isBusy, isFalse);
    expect(leaderboard.players, hasLength(1));
    await leaderboard.leave();
    expect(leaderboard.own, isNotNull);

    saved.offline = false;
    await leaderboard.load();
    expect(leaderboard.hasFailed, isFalse);
  });

  test('nobody joins with progress that could not be synced', () async {
    start(local: solvedUpTo(1));
    cloud.offline = true;
    await leaderboard.join(otter);
    expect(leaderboard.hasFailed, isTrue);
    expect(saved.saved, isEmpty);
    // The list itself still works.
    await leaderboard.load();
    expect(leaderboard.hasFailed, isFalse);
    expect(leaderboard.players, isEmpty);
  });

  test('forgets everything when the account changes', () async {
    start(local: solvedUpTo(1));
    await leaderboard.join(otter);
    await sync.signOut();
    expect(leaderboard.players, isNull);
    expect(leaderboard.own, isNull);
    expect(saved.saved, hasLength(1), reason: 'signing out is not leaving');

    await signIn();
    await leaderboard.load();
    expect(leaderboard.own!.name, otter);
  });

  test('ignores an answer for an account that has signed out', () async {
    saved = FakeLeaderboard([entryOf('ann', 3)]);
    start(local: solvedUpTo(1));
    final answer = Completer<void>();
    saved.whileUpdating = () => answer.future;
    final loading = leaderboard.load();
    await pumpEventQueue();
    accounts.endSession();
    answer.complete();
    await loading;
    expect(leaderboard.own, isNull);
    expect(leaderboard.players, isNull);
    expect(leaderboard.isBusy, isFalse);
  });
}
