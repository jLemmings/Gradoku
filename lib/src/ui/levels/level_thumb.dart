import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/levels/board_preview.dart';
import 'package:gradoku/src/ui/stars.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// One level in the level list: a preview of its gradient and its result.
class LevelThumb extends StatelessWidget {
  const new({
    required this.index,
    required this.stars,
    required this.isCurrent,
    required this.onTap,
    super.key,
  });

  final int index;

  /// Null if the level isn't solved yet.
  final int? stars;
  final bool isCurrent;

  /// Null if the level is locked.
  final VoidCallback? onTap;

  static const captionHeight = 22.0;

  /// Generating a level's colours takes a moment, so keep them.
  static final _colors = <int, List<int>>{};

  @override
  Widget build(BuildContext context) {
    final isLocked = onTap == null;
    final stars = this.stars;
    final spec = levelSpecAt(index);
    return Semantics(
      button: true,
      enabled: !isLocked,
      selected: isCurrent,
      label: [
        'Level ${index + 1}',
        if (isLocked) 'locked',
        if (stars != null) '$stars stars',
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: isCurrent
                        ? Border.all(color: Colors.white, width: 2)
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: BoardPreview(
                            spec: spec,
                            colors: isLocked
                                ? null
                                : _colors.putIfAbsent(
                                    index,
                                    () => levelColors(spec),
                                  ),
                            minGap: 1,
                          ),
                        ),
                        if (isLocked)
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: Color(0x99FFFFFF),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: captionHeight,
              child: Center(
                child: stars != null
                    ? Stars(earned: stars, size: 12)
                    : Text(
                        '${index + 1}',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isLocked ? null : FontWeight.w600,
                          color: isLocked ? AppColors.muted : AppColors.text,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
