import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';

import '../helpers/fakes.dart';
import '../helpers/solver.dart';

GameController _game([Progress progress = const Progress()]) =>
    GameController(ProgressController(FakeProgressRepository(), progress));

void _solve(GameController game) {
  for (final (from, to) in solutionFor(game.board)) {
    game.swap(from, to);
  }
}

void main() {
  // Level 1 is 4 × 4 with a fixed frame, so 5, 6, 9 and 10 can move.
  const a = 5;
  const b = 6;
  const anchor = 0;

  test('opens on the saved level', () {
    expect(_game(solvedUpTo(4)).level.number, 5);
  });

  test('tapping selects, deselects and swaps', () {
    final game = _game();
    final before = game.board.tiles;
    expect(game.tap(a), MoveResult.selected);
    expect(game.selected, a);
    expect(game.tap(a), MoveResult.deselected);
    expect(game.selected, isNull);
    game
      ..tap(a)
      ..tap(b);
    expect(game.selected, isNull);
    expect(game.moves, 1);
    expect(game.board.tiles[a], before[b]);
    expect(game.board.tiles[b], before[a]);
  });

  test('anchors ignore taps and swaps, and keep the selection', () {
    final game = _game()..tap(a);
    expect(game.tap(anchor), MoveResult.ignored);
    expect(game.swap(a, anchor), MoveResult.ignored);
    expect(game.selected, a);
    expect(game.moves, 0);
  });

  test('undo restores the board but the move still counts', () {
    final game = _game();
    final before = game.board.tiles;
    expect(game.canUndo, isFalse);
    game
      ..undo()
      ..swap(a, b)
      ..undo();
    expect(game.board.tiles, before);
    expect(game.moves, 1);
    expect(game.canUndo, isFalse);
  });

  test('restart goes back to the start', () {
    final game = _game()
      ..swap(a, b)
      ..tap(a)
      ..restart();
    expect(game.board, game.level.start);
    expect(game.moves, 0);
    expect(game.selected, isNull);
    expect(game.canUndo, isFalse);
  });

  test(
    'a perfect solve earns three stars, is recorded and locks the board',
    () {
      final game = _game();
      _solve(game);
      expect(game.isSolved, isTrue);
      expect(game.moves, game.level.perfectMoves);
      expect(game.stars, 3);
      expect(game.progress.resultOf(0)!.moves, game.moves);
      expect(game.canUndo, isFalse);
      expect(game.tap(a), MoveResult.ignored);
      expect(game.swap(a, b), MoveResult.ignored);
    },
  );

  test('wasted moves cost stars', () {
    final game = _game();
    for (var i = 0; i < 10; i++) {
      game
        ..swap(a, b)
        ..swap(a, b);
    }
    _solve(game);
    expect(game.stars, 1);
  });

  test('the last swap reports a win', () {
    final game = _game();
    final swaps = solutionFor(game.board);
    final results = [for (final (from, to) in swaps) game.swap(from, to)];
    expect(results.last, MoveResult.solved);
    expect(results.where((r) => r == MoveResult.solved), hasLength(1));
  });

  test('moves on to the next level and saves the position', () {
    final game = _game();
    _solve(game);
    game.nextLevel();
    expect(game.level.number, 2);
    expect(game.moves, 0);
    expect(game.progress.currentLevel, 1);
  });

  test('there is nothing after the last level', () {
    final game = _game(solvedUpTo(levelCount - 1));
    expect(game.level.number, levelCount);
    expect(game.hasNextLevel, isFalse);
    game.nextLevel();
    expect(game.level.number, levelCount);
  });

  test('every level can be solved through play', () {
    final game = _game();
    for (var i = 0; i < levelCount; i++) {
      expect(game.level.index, i);
      _solve(game);
      expect(game.isSolved, isTrue);
      game.nextLevel();
    }
    expect(game.progress.totalStars, game.progress.availableStars);
  });
}
