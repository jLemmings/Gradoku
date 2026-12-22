import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/domain/level_spec.dart';
import 'package:gradoku/src/domain/palette.dart';
import 'package:gradoku/src/domain/scoring.dart';

void main() {
  final levels = [for (var i = 0; i < levelCount; i++) Level.at(i)];

  group('catalog', () {
    test('has ten levels for every pack', () {
      expect(levelCount, levelPacks.length * levelsPerPack);
      for (var i = 0; i < levelPacks.length; i++) {
        expect(levelPacks[i].number, i + 1);
        expect(packOf(levelPacks[i].firstLevel), levelPacks[i]);
      }
    });

    test('has at least 1000 levels', () {
      expect(levelCount, greaterThanOrEqualTo(1000));
    });

    test('grids grow from 4 × 4 to 14 × 18', () {
      final sizes = [for (final pack in levelPacks) pack.rows * pack.cols];
      expect(sizes, [...sizes]..sort());
      expect(levelPacks.first.sizeLabel, '4 × 4');
      expect(levelPacks[11].sizeLabel, '12 × 12');
      expect(levelPacks.last.sizeLabel, '14 × 18');
    });

    test('colours get closer together all the way to the end', () {
      for (var i = 1; i < levelCount; i++) {
        expect(
          levelSpecAt(i).tileDistance,
          lessThanOrEqualTo(levelSpecAt(i - 1).tileDistance),
        );
      }
      // Averaged, because rounding to screen colours varies between levels.
      double typical(int from, int to) =>
          [
            for (final level in levels.sublist(from, to))
              closestPairDistance(level.colors),
          ].reduce((a, b) => a + b) /
          (to - from);
      for (var from = 200; from < levelCount; from += 80) {
        expect(typical(from, from + 80), lessThan(typical(from - 80, from)));
      }
    });

    test('levels get harder within a pack', () {
      for (final pack in levelPacks) {
        for (var i = 1; i < levelsPerPack; i++) {
          final easier = levelSpecAt(pack.firstLevel + i - 1);
          final harder = levelSpecAt(pack.firstLevel + i);
          expect(harder.contrast ?? 0, lessThanOrEqualTo(easier.contrast ?? 0));
          expect(
            harder.anchors.index,
            greaterThanOrEqualTo(easier.anchors.index),
          );
        }
      }
    });

    test('rejects levels that do not exist', () {
      expect(() => levelSpecAt(-1), throwsRangeError);
      expect(() => levelSpecAt(levelCount), throwsRangeError);
    });
  });

  group('every level', () {
    test('has tiles that can all be told apart', () {
      for (final level in levels) {
        expect(
          closestPairDistance(level.colors),
          greaterThanOrEqualTo(level.spec.tileDistance),
          reason: 'level ${level.number}',
        );
      }
    });

    test('starts unsolved, with its anchors in place', () {
      for (final level in levels) {
        expect(level.start.isSolved, isFalse);
        expect(level.start.anchors.every(level.start.isCorrect), isTrue);
        expect(level.start.tiles.toSet(), hasLength(level.colors.length));
        expect(level.perfectMoves, minSwaps(level.start));
        expect(level.perfectMoves, greaterThan(0));
      }
    });

    test('is the same each time it is generated', () {
      for (final level in levels) {
        final again = Level.at(level.index);
        expect(again.colors, level.colors);
        expect(again.start.tiles, level.start.tiles);
      }
    });
  });

  // Saved best scores belong to these exact boards. If this fails, a change
  // has altered levels that players may already have solved.
  test('level 1 has not changed', () {
    expect(levels.first.start.tiles, [
      0,
      1,
      2,
      3,
      4,
      6,
      9,
      7,
      8,
      5,
      10,
      11,
      12,
      13,
      14,
      15,
    ]);
    expect(levels.first.colors.first, 0xFFFE84B1);
  });

  test('no other level has changed either', () {
    // Checksums of every colour and starting position up to a level.
    var checksum = 0;
    final checksums = <int, int>{};
    for (final level in levels) {
      for (final value in [...level.colors, ...level.start.tiles]) {
        checksum = (checksum * 31 + value) % 2147483647;
      }
      checksums[level.number] = checksum;
    }
    expect(checksums[120], 482166641);
    expect(checksums[1000], 1259232728);
  });

  group('anchor patterns', () {
    test('leave tiles to move on every grid size', () {
      for (final pack in levelPacks) {
        for (final pattern in AnchorPattern.values) {
          final anchors = pattern.positions(pack.rows, pack.cols);
          expect(pack.rows * pack.cols - anchors.length, greaterThan(1));
        }
      }
    });

    test('get sparser', () {
      final counts = [
        for (final pattern in AnchorPattern.values)
          pattern.positions(5, 5).length,
      ];
      expect(counts, [16, 4, 3, 2]);
    });

    test('rule out mirrored and rotated solutions', () {
      const n = 5;
      final symmetries = <String, int Function(int, int)>{
        'mirror left-right': (r, c) => r * n + (n - 1 - c),
        'mirror top-bottom': (r, c) => (n - 1 - r) * n + c,
        'half turn': (r, c) => (n - 1 - r) * n + (n - 1 - c),
        'quarter turn': (r, c) => c * n + (n - 1 - r),
        'three-quarter turn': (r, c) => (n - 1 - c) * n + r,
        'transpose': (r, c) => c * n + r,
        'anti-transpose': (r, c) => (n - 1 - c) * n + (n - 1 - r),
      };
      for (final pattern in AnchorPattern.values) {
        final anchors = pattern.positions(n, n);
        for (final MapEntry(key: name, value: map) in symmetries.entries) {
          expect(
            anchors.every((p) => map(p ~/ n, p % n) == p),
            isFalse,
            reason: '$pattern allows a $name',
          );
        }
      }
    });
  });

  test('falls back to the clearest palette when none is good enough', () {
    List<int> generate(int attempts) => generateTileColors(
      seed: 3,
      rows: 12,
      cols: 12,
      tileDistance: 0.02,
      contrast: 0.2,
      maxAttempts: attempts,
    );
    expect(closestPairDistance(generate(20)), lessThan(0.02));
    expect(
      closestPairDistance(generate(20)),
      greaterThanOrEqualTo(closestPairDistance(generate(1))),
    );
  });
}
