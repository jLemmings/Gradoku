import 'package:gradoku/src/domain/scoring.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A row of earned and empty stars.
class Stars extends StatelessWidget {
  const new({required this.earned, required this.size, super.key});

  final int earned;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$earned of $maxStars stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < maxStars; i++)
          Icon(
            Icons.star_rounded,
            size: size,
            color: i < earned ? AppColors.star : AppColors.emptyStar,
          ),
      ],
    ),
  );
}

/// Stars earned so far, out of all there are.
class StarCount extends StatelessWidget {
  const new({required this.progress, super.key});

  final ProgressController progress;

  @override
  Widget build(BuildContext context) {
    final ProgressController(:totalStars, :availableStars) = progress;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 18, color: AppColors.star),
        const SizedBox(width: 4),
        Text(
          '$totalStars / $availableStars',
          semanticsLabel: '$totalStars of $availableStars stars',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.muted,
            fontFeatures: numberFeatures,
          ),
        ),
      ],
    );
  }
}
