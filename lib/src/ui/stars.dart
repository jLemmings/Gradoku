import 'package:gradoku/src/domain/scoring.dart';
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
