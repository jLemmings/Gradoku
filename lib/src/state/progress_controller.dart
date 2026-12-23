import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/progress_repository.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/domain/scoring.dart';

/// Which levels are solved and unlocked, and how well.
class ProgressController extends ChangeNotifier {
  new(this._repository, [this._progress = const Progress()]);

  static Future<ProgressController> load(ProgressRepository repository) async =>
      ProgressController(repository, await repository.load());

  final ProgressRepository _repository;
  Progress _progress;

  /// Everything that is saved, for syncing.
  Progress get value => _progress;

  /// The level played last, or the one after it if that was solved.
  int get currentLevel {
    final saved = _progress.currentLevel.clamp(0, levelCount - 1);
    return isUnlocked(saved) ? saved : 0;
  }

  /// The first level that isn't solved yet, or the last one if all are.
  int get nextLevel {
    for (var i = 0; i < levelCount; i++) {
      if (!isSolved(i)) return i;
    }
    return levelCount - 1;
  }

  int get solvedCount => _progress.results.length;

  int get totalStars =>
      _progress.results.values.fold(0, (sum, result) => sum + result.stars);

  int get availableStars => levelCount * maxStars;

  LevelResult? resultOf(int index) => _progress.results[index];

  bool isSolved(int index) => _progress.results.containsKey(index);

  /// A level opens once the one before it is solved.
  bool isUnlocked(int index) =>
      index == 0 || isSolved(index) || isSolved(index - 1);

  int solvedInPack(LevelPack pack) =>
      _levelsOf(pack).where(_progress.results.containsKey).length;

  void setCurrentLevel(int index) {
    if (index == _progress.currentLevel) return;
    _update(_progress.copyWith(currentLevel: index));
  }

  /// Saves a solved level, keeping the best result, and moves on to the next.
  void recordSolved(int index, {required int moves, required int stars}) {
    final best = LevelResult(stars: stars, moves: moves).best(resultOf(index));
    _update(
      _progress.copyWith(
        currentLevel: math.min(index + 1, levelCount - 1),
        results: {..._progress.results, index: best},
      ),
    );
  }

  /// Erases everything: on this device only, or [everywhere] if the player is
  /// signed in.
  void reset({bool everywhere = false}) => _update(
    everywhere
        ? Progress(resets: _progress.resets + 1, owner: _progress.owner)
        : const Progress(),
  );

  /// Takes over progress that was synced.
  void replace(Progress progress) => _update(progress);

  void _update(Progress progress) {
    _progress = progress;
    notifyListeners();
    unawaited(_repository.save(progress));
  }

  Iterable<int> _levelsOf(LevelPack pack) =>
      Iterable.generate(levelsPerPack, (i) => pack.firstLevel + i);
}
