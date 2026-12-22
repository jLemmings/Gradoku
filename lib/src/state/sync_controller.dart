import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/cloud_progress_repository.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/state/progress_controller.dart';

enum SyncStatus {
  idle,
  working,
  synced,
  syncFailed,
  signInFailed,
  deleteFailed,
}

/// What to do with progress on this device that belongs to someone else.
enum OtherProgress { add, discard }

/// Keeps the progress on this device and the player's account the same.
///
/// Signing in is optional. The copy on the device always comes first: the game
/// never waits for this, and a failed sync is simply tried again later.
class SyncController extends ChangeNotifier {
  new({required this._accounts, required this._cloud, required this._progress})
    : _account = _accounts.current {
    _progress.addListener(_onProgress);
    _signedOut = _accounts.signedOut.listen((_) => _forgetAccount());
  }

  /// Solving a level changes the progress a few times in a row.
  static const delay = Duration(seconds: 2);

  static const signOutPatience = Duration(seconds: 4);

  final AccountRepository _accounts;
  final CloudProgressRepository _cloud;
  final ProgressController _progress;
  late final StreamSubscription<void> _signedOut;

  Account? _account;
  SyncStatus _status = SyncStatus.idle;
  Progress? _lastSynced;
  Future<void>? _running;
  Timer? _timer;

  /// Null while signed out.
  Account? get account => _account;
  SyncStatus get status => _status;

  @override
  void dispose() {
    _timer?.cancel();
    _progress.removeListener(_onProgress);
    unawaited(_signedOut.cancel());
    super.dispose();
  }

  /// Signs in and syncs. If the progress here belongs to a different account,
  /// [askAboutOther] decides what happens to it; null cancels.
  Future<void> signIn({
    required Future<OtherProgress?> Function(Account account) askAboutOther,
  }) async {
    if (_status == SyncStatus.working || _account != null) return;
    _setStatus(SyncStatus.working);
    try {
      final account = await _accounts.signIn();
      if (account == null) return _setStatus(SyncStatus.idle);
      final owner = _progress.value.owner;
      if (owner != null && owner != account.id) {
        final choice = await askAboutOther(account);
        if (choice == null) {
          await _accounts.signOut();
          return _setStatus(SyncStatus.idle);
        }
        if (choice == OtherProgress.discard) {
          _progress.replace(Progress(owner: account.id));
        }
      }
      _account = account;
    } on SyncException catch (e) {
      debugPrint('$e');
      return _setStatus(SyncStatus.signInFailed);
    }
    // A sync for the previous account may still be giving up.
    await _running;
    await sync();
  }

  /// Leaves the progress on this device.
  Future<void> signOut() async {
    // Upload what is left, but don't make anyone wait for a connection.
    await sync().timeout(signOutPatience, onTimeout: () {});
    try {
      await _accounts.signOut();
    } on SyncException catch (e) {
      debugPrint('$e');
    }
    _forgetAccount();
  }

  /// Deletes the account and its saved progress, but not the progress on this
  /// device.
  Future<void> deleteAccount() async {
    final account = _account;
    if (account == null) return;
    try {
      if (!await _accounts.confirmIdentity()) return;
      await _running;
      // From here on nothing may be uploaded again.
      _account = null;
      _setStatus(SyncStatus.working);
      await _cloud.delete(account.id);
      await _accounts.delete();
      _progress.replace(
        Progress(
          currentLevel: _progress.value.currentLevel,
          results: _progress.value.results,
        ),
      );
      _forgetAccount();
    } on SyncException catch (e) {
      debugPrint('$e');
      _account = account;
      _setStatus(SyncStatus.deleteFailed);
    }
  }

  /// Syncs now. Does nothing while signed out.
  Future<void> sync() =>
      _running ??= _sync().whenComplete(() => _running = null);

  /// Syncs now if anything is waiting to be, such as when the app is closing.
  void flush() {
    if (_timer?.isActive ?? false) unawaited(sync());
  }

  Future<void> _sync() async {
    _timer?.cancel();
    final account = _account;
    if (account == null) return;
    _setStatus(SyncStatus.working);
    try {
      Progress merged;
      do {
        merged = await _cloud.sync(
          account.id,
          _progress.value,
          beforeCreating: _accounts.verify,
        );
        if (_account?.id != account.id) return;
        final local = _progress.value;
        _lastSynced = merged;
        _progress.replace(
          (local.owner == account.id ? local.merge(merged) : local.join(merged))
              .copyWith(owner: account.id),
        );
        // Again if a level was solved in the meantime.
      } while (!_progress.value.hasSameResults(merged));
      _timer?.cancel();
      _setStatus(SyncStatus.synced);
    } on SyncException catch (e) {
      debugPrint('$e');
      if (_account != null) _setStatus(SyncStatus.syncFailed);
    }
  }

  void _onProgress() {
    final lastSynced = _lastSynced;
    if (_account == null) return;
    if (lastSynced != null && _progress.value.hasSameResults(lastSynced)) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(sync()));
  }

  void _forgetAccount() {
    _timer?.cancel();
    _account = null;
    _lastSynced = null;
    _setStatus(SyncStatus.idle);
  }

  void _setStatus(SyncStatus status) {
    _status = status;
    notifyListeners();
  }
}
