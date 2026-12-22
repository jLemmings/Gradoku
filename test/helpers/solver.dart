import 'package:gradoku/src/domain/board.dart';

/// Swaps that solve [board] in the fewest moves.
List<(int, int)> solutionFor(Board board) {
  final swaps = <(int, int)>[];
  var current = board;
  for (var i = 0; i < board.tiles.length; i++) {
    if (current.isCorrect(i)) continue;
    final from = current.tiles.indexOf(i);
    swaps.add((from, i));
    current = current.swap(from, i);
  }
  return swaps;
}
