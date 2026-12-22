import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/board.dart';
import 'package:gradoku/src/domain/scoring.dart';
import 'package:gradoku/src/domain/seeded_random.dart';
import 'package:gradoku/src/domain/shuffler.dart';

Board _board(List<int> tiles, {Set<int> anchors = const {}}) =>
    Board(rows: 1, cols: tiles.length, tiles: tiles, anchors: anchors);

/// Fewest swaps found by trying every sequence, to check [minSwaps] against.
int _bruteForceSwaps(Board start) {
  final seen = {start.tiles.join(',')};
  final queue = Queue.of([(start, 0)]);
  while (true) {
    final (board, swaps) = queue.removeFirst();
    if (board.isSolved) return swaps;
    for (var a = 0; a < board.tiles.length; a++) {
      for (var b = a + 1; b < board.tiles.length; b++) {
        final next = board.swap(a, b);
        if (seen.add(next.tiles.join(','))) queue.add((next, swaps + 1));
      }
    }
  }
}

void main() {
  group('Board', () {
    test('swap exchanges two tiles and leaves the original alone', () {
      final board = _board([0, 1, 2]);
      expect(board.swap(0, 2).tiles, [2, 1, 0]);
      expect(board.tiles, [0, 1, 2]);
    });

    test('is solved only when every tile is home', () {
      expect(_board([0, 1, 2]).isSolved, isTrue);
      expect(_board([0, 2, 1]).isSolved, isFalse);
      expect(_board([0, 2, 1]).isCorrect(0), isTrue);
      expect(_board([0, 2, 1]).isCorrect(1), isFalse);
    });

    test('refuses to move anchors or swap a tile with itself', () {
      final board = _board([0, 2, 1], anchors: {0});
      expect(board.canSwap(1, 2), isTrue);
      expect(board.canSwap(1, 1), isFalse);
      expect(() => board.swap(0, 1), throwsArgumentError);
      expect(() => board.swap(1, 0), throwsArgumentError);
    });

    test('cannot be modified from outside', () {
      expect(() => _board([0, 1]).tiles[0] = 1, throwsUnsupportedError);
      expect(() => _board([0, 1]).anchors.add(1), throwsUnsupportedError);
    });
  });

  group('shuffleBoard', () {
    test('never returns a solved board, even with two free tiles', () {
      final solved = Board.solved(rows: 2, cols: 2, anchors: {0, 1});
      for (var seed = 0; seed < 200; seed++) {
        final shuffled = shuffleBoard(solved, SeededRandom(seed));
        expect(shuffled.tiles, [0, 1, 3, 2]);
      }
    });

    test('needs two tiles to move', () {
      final solved = Board.solved(rows: 2, cols: 2, anchors: {0, 1, 2});
      expect(() => shuffleBoard(solved, SeededRandom(1)), throwsArgumentError);
    });
  });

  group('minSwaps', () {
    test('matches brute force on small boards', () {
      final solved = Board.solved(rows: 2, cols: 3, anchors: const {});
      for (var seed = 0; seed < 25; seed++) {
        final board = shuffleBoard(solved, SeededRandom(seed));
        expect(minSwaps(board), _bruteForceSwaps(board));
      }
    });

    test('is zero for a solved board', () {
      expect(minSwaps(_board([0, 1, 2])), 0);
    });
  });

  test('starsFor changes exactly at its thresholds', () {
    int stars(int moves) => starsFor(moves: moves, perfect: 8);
    expect([8, 10].map(stars), everyElement(3));
    expect([11, 16].map(stars), everyElement(2));
    expect([17, 500].map(stars), everyElement(1));
  });
}
