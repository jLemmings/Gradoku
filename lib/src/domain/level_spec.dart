/// Which tiles are fixed in place, from easiest to hardest.
///
/// No pattern may look the same after rotating or mirroring the board.
/// Otherwise a mirrored gradient would look solved without being solved. That
/// is why [twoCorners] uses neighbouring corners and not opposite ones.
enum AnchorPattern {
  frame,
  corners,
  threeCorners,
  twoCorners;

  Set<int> positions(int rows, int cols) {
    const topLeft = 0;
    final topRight = cols - 1;
    final bottomLeft = (rows - 1) * cols;
    final bottomRight = rows * cols - 1;
    return switch (this) {
      frame => {
        for (var i = 0; i < rows * cols; i++)
          if (i < cols ||
              i >= bottomLeft ||
              i % cols == 0 ||
              i % cols == cols - 1)
            i,
      },
      corners => {topLeft, topRight, bottomLeft, bottomRight},
      threeCorners => {topLeft, topRight, bottomLeft},
      twoCorners => {topLeft, topRight},
    };
  }
}

/// Everything needed to generate one level.
class LevelSpec {
  const new({
    required this.index,
    required this.rows,
    required this.cols,
    required this.anchors,
    required this.seed,
    required this.tileDistance,
    this.contrast,
  });

  /// Zero-based position in the catalog.
  final int index;
  final int rows;
  final int cols;
  final AnchorPattern anchors;
  final int seed;

  /// Smallest difference allowed between any two tiles.
  ///
  /// It applies to every pair and not only to neighbours: two tiles that look
  /// alike anywhere on the board would make the level a guess.
  final double tileDistance;

  /// How far apart the corner colours are, from 0 (identical) to 1.
  ///
  /// Null brings them as close together as [tileDistance] allows.
  final double? contrast;
}
