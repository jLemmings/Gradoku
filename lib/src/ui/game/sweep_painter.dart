import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:gradoku/src/ui/game/board_geometry.dart';

/// A band of light that crosses the board from corner to corner on a win.
class SweepPainter extends CustomPainter {
  new({required this.progress, required this.geometry})
    : super(repaint: progress);

  final Animation<double> progress;
  final BoardGeometry geometry;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0 || progress.value == 1) return;
    const bandWidth = 0.3;
    final front = progress.value * (1 + 2 * bandWidth) - bandWidth;
    final radius = Radius.circular(geometry.tileRadius);
    for (var i = 0; i < geometry.rows * geometry.cols; i++) {
      final rect = geometry.rectOf(i);
      final along =
          (rect.center.dx / size.width + rect.center.dy / size.height) / 2;
      final strength = math.max(0, 1 - (along - front).abs() / bandWidth);
      if (strength == 0) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = Color.fromRGBO(255, 255, 255, strength * 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(SweepPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.geometry.size != geometry.size;
}
