import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/progress.dart';

const _good = LevelResult(stars: 3, moves: 10);
const _bad = LevelResult(stars: 1, moves: 30);

void main() {
  test('merging keeps every level and the best of each', () {
    const phone = Progress(currentLevel: 5, results: {0: _good, 1: _bad});
    const tablet = Progress(currentLevel: 9, results: {1: _good, 2: _bad});
    final merged = phone.merge(tablet);
    expect(merged.results, {0: _good, 1: _good, 2: _bad});
    expect(merged.currentLevel, 5, reason: 'each device has its own');
    expect(tablet.merge(phone).results, merged.results);
  });

  test('stars and moves can come from different games', () {
    const steady = LevelResult(stars: 2, moves: 20);
    const other = LevelResult(stars: 3, moves: 25);
    expect(steady.best(other), const LevelResult(stars: 3, moves: 20));
    expect(steady.best(null), steady);
  });

  test('results from before a reset are dropped, on either side', () {
    const old = Progress(results: {0: _good, 1: _good}, owner: 'ann');
    const reset = Progress(results: {0: _bad}, resets: 1, owner: 'ann');
    for (final merged in [old.merge(reset), reset.merge(old)]) {
      expect(merged.results, {0: _bad});
      expect(merged.resets, 1);
      expect(merged.owner, 'ann');
    }
  });

  test('joining keeps results whatever was reset', () {
    const account = Progress(results: {0: _bad}, resets: 3);
    const device = Progress(results: {0: _good, 1: _good});
    final joined = account.join(device);
    expect(joined.results, {0: _good, 1: _good});
    expect(joined.resets, 3);
  });

  test('equal results are recognised', () {
    const a = Progress(results: {0: _good}, currentLevel: 1);
    expect(a.hasSameResults(const Progress(results: {0: _good})), isTrue);
    expect(a.hasSameResults(const Progress(results: {0: _bad})), isFalse);
    expect(
      a.hasSameResults(const Progress(results: {0: _good}, resets: 1)),
      isFalse,
    );
    expect(_good.hashCode, const LevelResult(stars: 3, moves: 10).hashCode);
  });
}
