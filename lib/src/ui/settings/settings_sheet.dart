import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/settings/sync_section.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSheet extends StatelessWidget {
  const new({
    required this.settings,
    required this.onResetProgress,
    this.sync,
    super.key,
  });

  final SettingsController settings;
  final VoidCallback onResetProgress;

  /// Null where syncing isn't available.
  final SyncController? sync;

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Reset progress?'),
        content: Text(
          'This erases every solved level, star and best score'
          '${sync?.account == null ? '' : ' on all your devices'}. '
          "It can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Navigator.pop(context);
    onResetProgress();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) {
      final value = settings.value;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Settings',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
          ),
          _toggle(
            'Mark correct tiles',
            'Show a check on tiles that are in the right place',
            value: value.markCorrect,
            change: (on) => value.copyWith(markCorrect: on),
          ),
          _toggle(
            'Tile numbers',
            'Number the tiles, for playing without relying on colour',
            value: value.tileNumbers,
            change: (on) => value.copyWith(tileNumbers: on),
          ),
          _toggle(
            'Haptics',
            'Vibrate when tiles are picked up and swapped',
            value: value.haptics,
            change: (on) => value.copyWith(haptics: on),
          ),
          _toggle(
            'Reduce motion',
            'Swap tiles instantly and skip the winning animation',
            value: value.reduceMotion,
            change: (on) => value.copyWith(reduceMotion: on),
          ),
          if (sync case final sync?) SyncSection(sync: sync),
          ListTile(
            title: const Text('Reset progress'),
            subtitle: const Text('Start again from level 1'),
            trailing: const Icon(Icons.restart_alt_rounded),
            onTap: () => _confirmReset(context),
          ),
        ],
      );
    },
  );

  Widget _toggle(
    String title,
    String subtitle, {
    required bool value,
    required Settings Function(bool on) change,
  }) => SwitchListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    value: value,
    onChanged: (on) => settings.update(change(on)),
  );
}
