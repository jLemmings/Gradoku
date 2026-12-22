import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Move count, best result and undo, shown under the board while playing.
class GameHud extends StatelessWidget {
  const new({
    required this.moves,
    required this.best,
    required this.onUndo,
    super.key,
  });

  final int moves;
  final int? best;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              _Stat(value: '$moves', label: moves == 1 ? 'move' : 'moves'),
              const SizedBox(width: 24),
              _Stat(value: best == null ? '–' : '$best', label: 'best'),
            ],
          ),
        ),
      ),
      IconButton.filled(
        onPressed: onUndo,
        tooltip: 'Undo',
        style: IconButton.styleFrom(
          backgroundColor: AppColors.raised,
          foregroundColor: AppColors.text,
        ),
        icon: const Icon(Icons.undo_rounded),
      ),
    ],
  );
}

class _Stat extends StatelessWidget {
  const new({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            fontFeatures: numberFeatures,
          ),
        ),
        TextSpan(
          text: '  $label',
          style: const TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ],
    ),
  );
}
