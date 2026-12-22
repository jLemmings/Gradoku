import 'dart:math' as math;

import 'package:gradoku/src/domain/level_spec.dart';

const levelsPerPack = 10;

/// Ten levels that share a grid size.
class LevelPack {
  const new(
    this.number, {
    required this.rows,
    required this.cols,
    this.lowestContrast,
  });

  final int number;
  final int rows;
  final int cols;

  /// Contrast of the pack's last level, for the original packs. Null in later
  /// packs, whose colours are as close together as their distance allows.
  final double? lowestContrast;

  int get firstLevel => (number - 1) * levelsPerPack;

  String get sizeLabel => '$cols × $rows';
}

/// The first 120 levels: a new grid size in every pack.
const _originalPacks = [
  LevelPack(1, rows: 4, cols: 4, lowestContrast: 0.5),
  LevelPack(2, rows: 5, cols: 5, lowestContrast: 0.55),
  LevelPack(3, rows: 6, cols: 5, lowestContrast: 0.6),
  LevelPack(4, rows: 6, cols: 6, lowestContrast: 0.6),
  LevelPack(5, rows: 7, cols: 6, lowestContrast: 0.65),
  LevelPack(6, rows: 7, cols: 7, lowestContrast: 0.65),
  LevelPack(7, rows: 9, cols: 6, lowestContrast: 0.7),
  LevelPack(8, rows: 8, cols: 8, lowestContrast: 0.75),
  LevelPack(9, rows: 9, cols: 9, lowestContrast: 0.8),
  LevelPack(10, rows: 10, cols: 10, lowestContrast: 0.85),
  LevelPack(11, rows: 11, cols: 11, lowestContrast: 0.95),
  LevelPack(12, rows: 12, cols: 12, lowestContrast: 1),
];

/// Grid sizes after that, as (columns, rows).
///
/// They are tall because phones are. With 14 columns a tile is about 25 pixels
/// wide on a phone, which is as small as a finger can reliably hit.
const _laterSizes = [
  (12, 13),
  (12, 14),
  (12, 15),
  (13, 14),
  (12, 16),
  (13, 15),
  (13, 16),
  (13, 17),
  (14, 16),
  (14, 17),
  (14, 18),
];

const _packsPerLaterSize = 8;

final List<LevelPack> levelPacks = List.unmodifiable([
  ..._originalPacks,
  for (final (i, (cols, rows)) in _laterSizes.indexed)
    for (var j = 0; j < _packsPerLaterSize; j++)
      LevelPack(
        _originalPacks.length + i * _packsPerLaterSize + j + 1,
        rows: rows,
        cols: cols,
      ),
]);

const int levelCount = 1000;

const _originalLevelCount = 120;

/// Smallest difference between two tiles in the original levels. About the
/// least that is noticeable without comparing closely.
const _originalTileDistance = 0.02;

/// The same for the very last level. Side by side, tiles this similar can
/// still be told apart.
const _lastTileDistance = 0.011;

const List<AnchorPattern> _anchorsWithinPack = [
  AnchorPattern.frame,
  AnchorPattern.corners,
  AnchorPattern.corners,
  AnchorPattern.corners,
  AnchorPattern.corners,
  AnchorPattern.threeCorners,
  AnchorPattern.threeCorners,
  AnchorPattern.twoCorners,
  AnchorPattern.twoCorners,
  AnchorPattern.twoCorners,
];

LevelPack packOf(int levelIndex) => levelPacks[levelIndex ~/ levelsPerPack];

/// The level at zero-based [index]. Always the same for a given index.
LevelSpec levelSpecAt(int index) {
  RangeError.checkValidIndex(index, null, 'index', levelCount);
  final pack = packOf(index);
  final step = index % levelsPerPack;
  final lowestContrast = pack.lowestContrast;
  return LevelSpec(
    index: index,
    rows: pack.rows,
    cols: pack.cols,
    anchors: _anchorsWithinPack[step],
    seed: index + 1,
    tileDistance: _tileDistanceAt(index),
    contrast: lowestContrast == null
        ? null
        : 1 - (1 - lowestContrast) * step / (levelsPerPack - 1),
  );
}

/// Falls by the same percentage with every level after the original ones.
double _tileDistanceAt(int index) {
  if (index < _originalLevelCount) return _originalTileDistance;
  final progress =
      (index - _originalLevelCount + 1) / (levelCount - _originalLevelCount);
  return _originalTileDistance *
      math.pow(_lastTileDistance / _originalTileDistance, progress);
}
