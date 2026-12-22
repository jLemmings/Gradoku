import 'dart:math' as math;
import 'dart:ui';

/// Where tiles sit within a board of a given pixel size.
class BoardGeometry {
  new({
    required this.rows,
    required this.cols,
    required this.size,
    double minGap = 2,
  }) : gap = math.max(minGap, size.width / cols * 0.08);

  final int rows;
  final int cols;
  final Size size;
  final double gap;

  double get _tileWidth => (size.width - gap * (cols - 1)) / cols;
  double get _tileHeight => (size.height - gap * (rows - 1)) / rows;

  double get tileRadius => _tileWidth * 0.17;

  Rect rectOf(int position) => Rect.fromLTWH(
    position % cols * (_tileWidth + gap),
    position ~/ cols * (_tileHeight + gap),
    _tileWidth,
    _tileHeight,
  );

  /// The position nearest to [point], including points in the gaps.
  int positionAt(Offset point) {
    final col = (point.dx / size.width * cols).floor().clamp(0, cols - 1);
    final row = (point.dy / size.height * rows).floor().clamp(0, rows - 1);
    return row * cols + col;
  }
}
