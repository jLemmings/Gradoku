import 'package:material_ui/material_ui.dart';

/// The large button that starts the next level.
class PlayButton extends StatelessWidget {
  const new({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  static const height = 58.0;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(height)),
    icon: const Icon(Icons.play_arrow_rounded, size: 26),
    label: Text(
      label,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    ),
  );
}
