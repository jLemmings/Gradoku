import 'dart:async';

import 'package:gradoku/src/state/sync_controller.dart';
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
          onTap: () => unawaited(
            sync.signIn(askAboutOther: (other) => _ask(context, other.email)),
          ),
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
            subtitle: const Text('Erase the account and its synced progress'),
            trailing: const Icon(Icons.person_remove_outlined),
            enabled: !isWorking,
            onTap: () => unawaited(_confirmDelete(context)),
          ),
        ],
      );
    },
  );

  Future<OtherProgress?> _ask(BuildContext context, String email) async {
    if (!context.mounted) return null;
    return await showDialog<OtherProgress>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Keep the progress on this device?'),
        content: Text(
          'It was synced with a different account. You can add it to $email, '
          'or replace it with what $email has saved. Replacing it loses '
          'anything solved here while signed out.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, OtherProgress.discard),
            child: const Text('Replace'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, OtherProgress.add),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Delete account?'),
        content: const Text(
          "This erases your Gradoku account and its synced progress. It can't "
          'be undone. The progress on this device stays, and your Google '
          'account is not affected. Google will ask you to confirm that it is '
          'you.',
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
