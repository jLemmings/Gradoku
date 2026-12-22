import 'package:gradoku/src/domain/board.dart';

const maxStars = 3;

/// The fewest swaps that solve [board]: its tiles minus its cycles.
int minSwaps(Board board) {
  final seen = List.filled(board.tiles.length, false);
  var cycles = 0;
  for (var start = 0; start < seen.length; start++) {
    if (seen[start]) continue;
    cycles++;
    for (var i = start; !seen[i]; i = board.tiles[i]) {
      seen[i] = true;
    }
  }
  return board.tiles.length - cycles;
}

/// Stars for solving a level in [moves] when [perfect] is the minimum.
int starsFor({required int moves, required int perfect}) {
  if (moves <= perfect * 1.25) return 3;
  if (moves <= perfect * 2) return 2;
  return 1;
}
