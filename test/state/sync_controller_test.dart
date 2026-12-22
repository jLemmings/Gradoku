import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';

import '../helpers/fakes.dart';

/// One device. Several can share a cloud.
class _Device {
  new(this.cloud, {Account? account, Progress progress = const Progress()})
    : accounts = FakeAccounts(current: account),
      progress = ProgressController(FakeProgressRepository(), progress) {
    sync = SyncController(
      accounts: accounts,
      cloud: cloud,
      progress: this.progress,
    );
    addTearDown(sync.dispose);
  }

  final FakeCloud cloud;
  final FakeAccounts accounts;
  final ProgressController progress;
  late final SyncController sync;
  final asked = <String>[];

  Future<void> signIn({OtherProgress? choice}) => sync.signIn(
    askAboutOther: (account) async {
      asked.add(account.id);
      return choice;
    },
  );
}

void main() {
  late FakeCloud cloud;
  setUp(() => cloud = FakeCloud());

  test('nothing is sent while signed out', () {
    fakeAsync((async) {
      final device = _Device(cloud)
        ..progress.recordSolved(0, moves: 4, stars: 3);
      unawaited(device.sync.sync());
      async.elapse(const Duration(minutes: 1));
      expect(cloud.syncs, 0);
      expect(device.sync.status, SyncStatus.idle);
    });
  });

  test('signing in combines both sides', () async {
    cloud.saved['ann'] = solvedUpTo(5);
    final device = _Device(cloud, progress: solvedUpTo(2, moves: 9));
    await device.signIn();
    expect(device.sync.account!.id, 'ann');
    expect(device.sync.status, SyncStatus.synced);
    expect(device.progress.solvedCount, 5);
    expect(device.progress.resultOf(0)!.moves, 9);
    expect(cloud.saved['ann']!.results[0]!.moves, 9);
    expect(device.asked, isEmpty);
  });

  test('solved levels are sent together after a moment', () {
    fakeAsync((async) {
      final device = _Device(cloud, account: ann);
      unawaited(device.sync.sync());
      async.flushMicrotasks();
      expect(cloud.syncs, 1);
      device.progress
        ..recordSolved(0, moves: 4, stars: 3)
        ..recordSolved(1, moves: 4, stars: 3);
      async.elapse(SyncController.delay);
      expect(cloud.syncs, 2);
      expect(cloud.saved['ann']!.results, hasLength(2));

      // Opening another level is nothing new.
      device.progress.setCurrentLevel(0);
      async.elapse(const Duration(minutes: 1));
      expect(cloud.syncs, 2);
    });
  });

  test('closing the app sends what is waiting', () {
    fakeAsync((async) {
      final device = _Device(cloud, account: ann);
      unawaited(device.sync.sync());
      async.flushMicrotasks();
      device.sync.flush();
      async.flushMicrotasks();
      expect(cloud.syncs, 1);
      device.progress.recordSolved(0, moves: 4, stars: 3);
      device.sync.flush();
      async.flushMicrotasks();
      expect(cloud.saved['ann']!.results, hasLength(1));
    });
  });

  test('a level solved during a sync is kept and sent too', () async {
    final device = _Device(cloud, account: ann);
    cloud.whileSyncing = () async {
      cloud.whileSyncing = null;
      device.progress.recordSolved(0, moves: 4, stars: 3);
    };
    // Two at once are one.
    await Future.wait([device.sync.sync(), device.sync.sync()]);
    expect(cloud.syncs, 2);
    expect(device.progress.solvedCount, 1);
    expect(cloud.saved['ann']!.results, hasLength(1));
  });

  test('offline progress is safe and sent later', () async {
    final device = _Device(cloud, account: ann, progress: solvedUpTo(3));
    cloud.offline = true;
    await device.sync.sync();
    expect(device.sync.status, SyncStatus.syncFailed);
    expect(device.progress.solvedCount, 3);
    cloud.offline = false;
    await device.sync.sync();
    expect(device.sync.status, SyncStatus.synced);
    expect(cloud.saved['ann']!.results, hasLength(3));
  });

  group('resetting', () {
    test('reaches the other devices for good', () async {
      final phone = _Device(cloud, account: ann, progress: solvedUpTo(5));
      final tablet = _Device(cloud, account: ann);
      await phone.sync.sync();
      await tablet.sync.sync();
      expect(tablet.progress.solvedCount, 5);

      phone.progress.reset(everywhere: true);
      await phone.sync.sync();
      await tablet.sync.sync();
      expect(tablet.progress.solvedCount, 0);
      await phone.sync.sync();
      expect(phone.progress.solvedCount, 0);
    });

    test('while signed out leaves the account alone', () async {
      final device = _Device(cloud, account: ann, progress: solvedUpTo(5));
      await device.sync.sync();
      await device.sync.signOut();
      device.progress.reset();
      await device.signIn();
      expect(device.asked, isEmpty);
      expect(device.progress.solvedCount, 5);
    });

    test('closes a level that is locked again', () async {
      final device = _Device(cloud, account: ann, progress: solvedUpTo(5));
      final game = GameController(device.progress);
      addTearDown(game.dispose);
      await device.sync.sync();
      expect(game.level.number, 6);
      cloud.saved['ann'] = const Progress(resets: 1);
      await device.sync.sync();
      expect(game.level.number, 1);
    });
  });

  group('a different account on the same device', () {
    late _Device device;
    setUp(() async {
      cloud.saved['bob'] = solvedUpTo(1);
      device = _Device(cloud, account: ann, progress: solvedUpTo(4));
      await device.sync.sync();
      await device.sync.signOut();
      device.accounts.next = bob;
    });

    test('can take over the progress', () async {
      await device.signIn(choice: OtherProgress.add);
      expect(device.asked, ['bob']);
      expect(device.progress.solvedCount, 4);
      expect(cloud.saved['bob']!.results, hasLength(4));
    });

    test('can use its own instead', () async {
      await device.signIn(choice: OtherProgress.discard);
      expect(device.progress.solvedCount, 1);
      expect(cloud.saved['bob']!.results, hasLength(1));
      expect(cloud.saved['ann']!.results, hasLength(4));
    });

    test('can back out', () async {
      await device.signIn();
      expect(device.sync.account, isNull);
      expect(device.accounts.current, isNull);
      expect(device.progress.solvedCount, 4);
      expect(cloud.saved['bob']!.results, hasLength(1));
    });

    test('is not asked when the same one returns', () async {
      device.accounts.next = ann;
      await device.signIn();
      expect(device.asked, isEmpty);
    });
  });

  test('changing your mind or failing to sign in changes nothing', () async {
    final device = _Device(cloud)..accounts.next = null;
    await device.signIn();
    expect(device.sync.status, SyncStatus.idle);
    device.accounts.offline = true;
    await device.signIn();
    expect(device.sync.status, SyncStatus.signInFailed);
    expect(device.sync.account, isNull);
  });

  test('signing out does not wait for a connection', () {
    fakeAsync((async) {
      final stuck = Completer<void>();
      final device = _Device(cloud, account: ann, progress: solvedUpTo(2));
      cloud.whileSyncing = () => stuck.future;
      device.accounts.offline = true;
      unawaited(device.sync.signOut());
      async.elapse(SyncController.signOutPatience);
      expect(device.sync.account, isNull);
      expect(device.sync.status, SyncStatus.idle);

      // The late answer no longer matters.
      device.progress.reset();
      stuck.complete();
      async.flushMicrotasks();
      expect(device.progress.solvedCount, 0);
      expect(device.sync.status, SyncStatus.idle);
    });
  });

  group('deleting the account', () {
    late _Device device;
    setUp(() async {
      device = _Device(cloud, account: ann, progress: solvedUpTo(3));
      await device.sync.sync();
    });

    test('erases the synced copy and keeps this one', () async {
      await device.sync.deleteAccount();
      expect(cloud.saved, isEmpty);
      expect(device.accounts.current, isNull);
      expect(device.sync.account, isNull);
      expect(device.progress.solvedCount, 3);
      expect(device.progress.value.owner, isNull);
      await device.sync.deleteAccount();
      expect(cloud.saved, isEmpty);
    });

    test('needs confirmation', () async {
      device.accounts.next = null;
      await device.sync.deleteAccount();
      expect(cloud.saved, isNotEmpty);
      expect(device.sync.account, isNotNull);
    });

    test('can fail and be tried again', () async {
      cloud.offline = true;
      await device.sync.deleteAccount();
      expect(device.sync.status, SyncStatus.deleteFailed);
      expect(device.sync.account!.id, 'ann');
      cloud.offline = false;
      await device.sync.deleteAccount();
      expect(cloud.saved, isEmpty);
    });

    test('is not undone by another device that is still signed in', () async {
      final tablet = _Device(cloud, account: ann, progress: solvedUpTo(3));
      await device.sync.deleteAccount();
      tablet.accounts.deleted = true;
      await tablet.sync.sync();
      expect(cloud.saved, isEmpty);
      expect(tablet.sync.account, isNull);
      expect(tablet.sync.status, SyncStatus.idle);
      expect(tablet.progress.solvedCount, 3);
    });
  });
}
