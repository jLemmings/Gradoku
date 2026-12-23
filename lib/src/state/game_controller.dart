import 'package:flutter/foundation.dart';
import 'package:gradoku/src/domain/board.dart';
import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/domain/scoring.dart';
import 'package:gradoku/src/state/progress_controller.dart';

/// What a tap or drag did, so the UI can give matching feedback.
enum MoveResult { ignored, selected, deselected, swapped, solved }

/// The level being played.
class GameController extends ChangeNotifier {
  new(this.progress) : _level = Level.at(progress.currentLevel) {
    _board = _level.start;
    progress.addListener(_leaveLockedLevel);
  }

  final ProgressController progress;

  Level _level;
  late Board _board;
  final _history = <Board>[];
  int _moves = 0;
  int? _selected;

  Level get level => _level;
  Board get board => _board;
  int get moves => _moves;

  /// Position of the tile waiting for a swap partner.
  int? get selected => _selected;

  bool get isSolved => _board.isSolved;
  bool get canUndo => _history.isNotEmpty && !isSolved;
  bool get hasNextLevel => _level.index + 1 < levelCount;

  /// Stars for the current move count.
  int get stars => starsFor(moves: _moves, perfect: _level.perfectMoves);

  @override
  void dispose() {
    progress.removeListener(_leaveLockedLevel);
    super.dispose();
  }

  /// Another device may have reset the progress while this level was open.
  void _leaveLockedLevel() {
    if (!progress.isUnlocked(_level.index)) loadLevel(progress.currentLevel);
  }

  void loadLevel(int index) {
    _level = Level.at(index);
    progress.setCurrentLevel(index);
    restart();
  }

  void nextLevel() {
    if (hasNextLevel) loadLevel(_level.index + 1);
  }

  void restart() {
    _board = _level.start;
    _history.clear();
    _moves = 0;
    _selected = null;
    notifyListeners();
  }

  /// Selects a tile, or swaps it with the one already selected.
  MoveResult tap(int position) {
    if (isSolved || _board.isAnchor(position)) return MoveResult.ignored;
    final first = _selected;
    if (first != null && first != position) return swap(first, position);
    _selected = first == null ? position : null;
    notifyListeners();
    return first == null ? MoveResult.selected : MoveResult.deselected;
  }

  MoveResult swap(int a, int b) {
    if (isSolved || !_board.canSwap(a, b)) return MoveResult.ignored;
    _history.add(_board);
    _board = _board.swap(a, b);
    _moves++;
    _selected = null;
    if (isSolved) {
      progress.recordSolved(_level.index, moves: _moves, stars: stars);
    }
    notifyListeners();
    return isSolved ? MoveResult.solved : MoveResult.swapped;
  }

  /// Puts the last swap back. The move still counts, so undoing can't be used
  /// to try swaps for free.
  void undo() {
    if (!canUndo) return;
    _board = _history.removeLast();
    _selected = null;
    notifyListeners();
  }
}
