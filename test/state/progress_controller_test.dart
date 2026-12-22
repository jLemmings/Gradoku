import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/progress_controller.dart';

import '../helpers/fakes.dart';

void main() {
  test('only level 1 is unlocked at first', () {
    final progress = ProgressController(FakeProgressRepository());
    expect(progress.isUnlocked(0), isTrue);
    expect(progress.isUnlocked(1), isFalse);
    expect(progress.totalStars, 0);
    expect(progress.availableStars, 3000);
  });

  test('solving a level unlocks the next, moves on, saves and notifies', () {
    final store = FakeProgressRepository();
    var notified = 0;
    final progress = ProgressController(store)
      ..addListener(() => notified++)
      ..recordSolved(0, moves: 5, stars: 2);
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.isUnlocked(2), isFalse);
    expect(progress.currentLevel, 1);
    expect(store.saved.results[0]!.moves, 5);
    expect(notified, 1);
  });

  test('the next level is the first unsolved one', () {
    int nextAfter(int solved) => ProgressController(
      FakeProgressRepository(),
      solvedUpTo(solved),
    ).nextLevel;
    expect(nextAfter(0), 0);
    expect(nextAfter(4), 4);
    expect(nextAfter(levelCount), levelCount - 1);
    // Replaying an old level doesn't change it.
    final progress = ProgressController(FakeProgressRepository(), solvedUpTo(4))
      ..recordSolved(1, moves: 9, stars: 1);
    expect(progress.nextLevel, 4);
    expect(progress.solvedCount, 4);
  });

  test('keeps the best of repeated results', () {
    final progress = ProgressController(FakeProgressRepository())
      ..recordSolved(0, moves: 9, stars: 2)
      ..recordSolved(0, moves: 5, stars: 3)
      ..recordSolved(0, moves: 20, stars: 1);
    expect(progress.resultOf(0)!.moves, 5);
    expect(progress.resultOf(0)!.stars, 3);
    expect(progress.totalStars, 3);
  });

  test('stays on the last level after solving it', () {
    final progress = ProgressController(
      FakeProgressRepository(),
      solvedUpTo(levelCount - 1),
    )..recordSolved(levelCount - 1, moves: 200, stars: 1);
    expect(progress.currentLevel, levelCount - 1);
  });

  test('opens on level 1 if the saved level is locked or out of range', () {
    int openedOn(int saved) => ProgressController(
      FakeProgressRepository(),
      Progress(currentLevel: saved),
    ).currentLevel;
    expect(openedOn(7), 0);
    expect(openedOn(9999), 0);
    expect(openedOn(-3), 0);
  });

  test('counts solved levels and stars per pack', () {
    final progress = ProgressController(
      FakeProgressRepository(),
      solvedUpTo(12, stars: 2),
    );
    expect(progress.solvedInPack(levelPacks[0]), 10);
    expect(progress.solvedInPack(levelPacks[1]), 2);
    expect(progress.solvedInPack(levelPacks[2]), 0);
  });

  test('reset erases everything', () async {
    final store = FakeProgressRepository(solvedUpTo(3));
    final progress = await ProgressController.load(store);
    expect(progress.currentLevel, 3);
    progress.reset();
    expect(progress.totalStars, 0);
    expect(store.saved.results, isEmpty);
  });

  test('saves the current level only when it changes', () {
    var notified = 0;
    final store = FakeProgressRepository(solvedUpTo(3));
    ProgressController(store, store.saved)
      ..addListener(() => notified++)
      ..setCurrentLevel(3)
      ..setCurrentLevel(1);
    expect(notified, 1);
    expect(store.saved.currentLevel, 1);
    expect(store.saved.results, hasLength(3));
  });
}
