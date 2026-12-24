import 'package:gradoku/src/state/sync_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Signs in, asking what to do if the progress on this device belongs to a
/// different account.
Future<void> signIn(BuildContext context, SyncController sync) =>
    sync.signIn(askAboutOther: (other) => _ask(context, other.email));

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
