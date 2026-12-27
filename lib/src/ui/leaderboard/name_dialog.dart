import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/domain/seeded_random.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the player pick a name for the leaderboard and says what others will
/// see. Returns null if they change their mind.
Future<PlayerName?> askForName(BuildContext context, {PlayerName? current}) =>
    showDialog<PlayerName>(
      context: context,
      builder: (context) => NameDialog(current: current),
    );

class NameDialog extends StatefulWidget {
  const new({this.current, super.key});

  /// Null when joining.
  final PlayerName? current;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  final _random = SeededRandom(DateTime.now().millisecondsSinceEpoch);
  late PlayerName _name = widget.current ?? PlayerName.random(_random);

  void _change() {
    final before = _name;
    setState(() {
      while (_name == before) {
        _name = PlayerName.random(_random);
      }
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Your name on the leaderboard'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            NameDot(name: _name, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                liveRegion: true,
                // Any larger and long words break in the middle.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: Text(
                    _name.label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _change,
          icon: const Icon(Icons.casino_outlined),
          label: const Text('Another name'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Other players will see this name, your stars and how many levels '
          "you have solved. They can't see your email address. You can leave "
          'at any time.',
          style: TextStyle(color: AppColors.muted, height: 1.45),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _name),
        child: Text(widget.current == null ? 'Join' : 'Save'),
      ),
    ],
  );
}

/// A dot in the colour the player is named after.
class NameDot extends StatelessWidget {
  const new({required this.name, required this.size, super.key});

  final PlayerName name;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Color(name.argb),
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
  );
}
