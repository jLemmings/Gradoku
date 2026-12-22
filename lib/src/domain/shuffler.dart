import 'package:gradoku/src/domain/board.dart';
import 'package:gradoku/src/domain/seeded_random.dart';

/// Shuffles every tile that isn't an anchor. The result is never solved.
Board shuffleBoard(Board solved, SeededRandom random) {
  final free = [
    for (var i = 0; i < solved.tiles.length; i++)
      if (!solved.isAnchor(i)) i,
  ];
  if (free.length < 2) {
    throw ArgumentError('A board needs at least two tiles that can move');
  }
  Board shuffled;
  do {
    final tiles = [...solved.tiles];
    for (var i = free.length - 1; i > 0; i--) {
      final a = free[i];
      final b = free[random.nextInt(i + 1)];
      final tile = tiles[a];
      tiles[a] = tiles[b];
      tiles[b] = tile;
    }
    shuffled = Board(
      rows: solved.rows,
      cols: solved.cols,
      tiles: tiles,
      anchors: solved.anchors,
    );
  } while (shuffled.isSolved);
  return shuffled;
}
