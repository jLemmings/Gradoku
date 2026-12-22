import 'dart:typed_data';
import 'dart:ui';

import 'package:gradoku/src/domain/level_spec.dart';
import 'package:gradoku/src/ui/game/board_geometry.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A small, still picture of a board. Fills the space it is given.
class BoardPreview extends StatelessWidget {
  const new({
    required this.spec,
    required this.colors,
    this.tiles,
    this.minGap = 2,
    super.key,
  });

  final LevelSpec spec;

  /// The colour of each tile, or null for a grey grid.
  final List<int>? colors;

  /// Which tile is at each position. Null shows the solved board.
  final List<int>? tiles;
  final double minGap;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _BoardPainter(this));
}

class _BoardPainter extends CustomPainter {
  new(this.board);

  final BoardPreview board;

  @override
  void paint(Canvas canvas, Size size) {
    final BoardPreview(:spec, :colors, :tiles) = board;
    final geometry = BoardGeometry(
      rows: spec.rows,
      cols: spec.cols,
      size: size,
      minGap: board.minGap,
    );
    final rects = [
      for (var i = 0; i < spec.rows * spec.cols; i++) geometry.rectOf(i),
    ];
    final argb = [
      for (var i = 0; i < rects.length; i++)
        colors?[tiles?[i] ?? i] ?? AppColors.raised.toARGB32(),
    ];
    // Corners this small can't be seen, and a screen of big levels has
    // thousands of tiles, so draw each board in one go.
    if (geometry.tileRadius < 1) return _paintAtOnce(canvas, rects, argb);
    final radius = Radius.circular(geometry.tileRadius);
    for (final (i, rect) in rects.indexed) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = Color(argb[i]),
      );
    }
  }

  void _paintAtOnce(Canvas canvas, List<Rect> rects, List<int> argb) {
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.fromList([
        for (final Rect(:left, :top, :right, :bottom) in rects) ...[
          ...[left, top, right, top, left, bottom],
          ...[right, top, right, bottom, left, bottom],
        ],
      ]),
      colors: Int32List.fromList([
        for (final color in argb)
          for (var corner = 0; corner < 6; corner++) color,
      ]),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) =>
      oldDelegate.board.spec.index != board.spec.index ||
      oldDelegate.board.colors != board.colors ||
      oldDelegate.board.tiles != board.tiles;
}
