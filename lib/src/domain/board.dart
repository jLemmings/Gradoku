/// The arrangement of tiles on a grid. Immutable.
///
/// A tile is identified by the position it belongs in, so the board is solved
/// when `tiles[position] == position` everywhere.
class Board {
  new({
    required this.rows,
    required this.cols,
    required List<int> tiles,
    required Set<int> anchors,
  }) : assert(tiles.length == rows * cols, 'one tile per position'),
       tiles = List.unmodifiable(tiles),
       anchors = Set.unmodifiable(anchors);

  new solved({required int rows, required int cols, required Set<int> anchors})
    : this(
        rows: rows,
        cols: cols,
        tiles: List.generate(rows * cols, (i) => i),
        anchors: anchors,
      );

  final int rows;
  final int cols;
  final List<int> tiles;

  /// Positions whose tile can't be moved.
  final Set<int> anchors;

  bool isAnchor(int position) => anchors.contains(position);

  bool isCorrect(int position) => tiles[position] == position;

  bool get isSolved {
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] != i) return false;
    }
    return true;
  }

  bool canSwap(int a, int b) => a != b && !isAnchor(a) && !isAnchor(b);

  Board swap(int a, int b) {
    if (!canSwap(a, b)) throw ArgumentError('Cannot swap $a and $b');
    final next = [...tiles];
    next[a] = tiles[b];
    next[b] = tiles[a];
    return Board(rows: rows, cols: cols, tiles: next, anchors: anchors);
  }
}
