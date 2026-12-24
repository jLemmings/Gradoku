import 'dart:async';

import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/settings/sign_in.dart';
import 'package:material_ui/material_ui.dart';

/// Signing in, and the account once signed in. Entirely optional.
class SyncSection extends StatelessWidget {
  const new({required this.sync, super.key});

  final SyncController sync;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sync,
    builder: (context, _) {
      final account = sync.account;
      final isWorking = sync.status == SyncStatus.working;
      if (account == null) {
        return ListTile(
          title: const Text('Sync between devices'),
          subtitle: Text(switch (sync.status) {
            SyncStatus.working => 'Signing in…',
            SyncStatus.signInFailed =>
              "That didn't work. Check your connection and try again.",
            _ =>
              'Sign in with Google to have your progress on all your devices. '
                  'You can play without it.',
          }),
          trailing: const Icon(Icons.sync_rounded),
          enabled: !isWorking,
          onTap: () => unawaited(signIn(context, sync)),
        );
      }
      return Column(
        children: [
          ListTile(
            title: Text(account.email),
            subtitle: Text(switch (sync.status) {
              SyncStatus.working => 'Syncing…',
              SyncStatus.syncFailed =>
                "Couldn't sync. Your progress is safe on this device. "
                    'Tap to try again.',
              SyncStatus.deleteFailed =>
                "Couldn't delete the account. Check your connection and try "
                    'again.',
              _ => 'Your progress is synced',
            }),
            trailing: const Icon(Icons.sync_rounded),
            enabled: !isWorking,
            onTap: () => unawaited(sync.sync()),
          ),
          ListTile(
            title: const Text('Sign out'),
            subtitle: const Text('Your progress stays on this device'),
            trailing: const Icon(Icons.logout_rounded),
            enabled: !isWorking,
            onTap: () => unawaited(sync.signOut()),
          ),
          ListTile(
            title: const Text('Delete account'),
            subtitle: const Text(
              'Erase the account, its synced progress and leaderboard entry',
            ),
            trailing: const Icon(Icons.person_remove_outlined),
            enabled: !isWorking,
            onTap: () => unawaited(_confirmDelete(context)),
          ),
        ],
      );
    },
  );

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Delete account?'),
        content: const Text(
          'This erases your Gradoku account, its synced progress and its place '
          "on the leaderboard. It can't be undone. The progress on this device "
          'stays, and your Google account is not affected. Google will ask you '
          'to confirm that it is you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await sync.deleteAccount();
  }
}
