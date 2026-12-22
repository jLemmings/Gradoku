import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/game/board_geometry.dart';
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

  @override
  Widget build(BuildContext context) {
    final isLocked = onTap == null;
    final stars = this.stars;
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
                          child: CustomPaint(
                            painter: _PreviewPainter(index, isLocked: isLocked),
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
                    : isLocked
                    ? null
                    : Text(
                        '${index + 1}',
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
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

/// Paints a level's solved gradient, or a grey grid if it is locked.
class _PreviewPainter extends CustomPainter {
  new(this.index, {required this.isLocked});

  final int index;
  final bool isLocked;

  /// Generating a big level's colours takes a moment, so keep them.
  static final _colors = <int, List<int>>{};

  @override
  void paint(Canvas canvas, Size size) {
    final spec = levelSpecAt(index);
    final geometry = BoardGeometry(
      rows: spec.rows,
      cols: spec.cols,
      size: size,
      minGap: 1,
    );
    final radius = Radius.circular(geometry.tileRadius);
    final colors = isLocked
        ? null
        : _colors.putIfAbsent(index, () => levelColors(spec));
    for (var i = 0; i < spec.rows * spec.cols; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(geometry.rectOf(i), radius),
        Paint()..color = colors == null ? AppColors.raised : Color(colors[i]),
      );
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.isLocked != isLocked;
}
