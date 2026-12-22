import 'package:gradoku/src/domain/level_spec.dart';

const levelsPerPack = 10;

/// Ten levels that share a grid size.
class LevelPack {
  const new(
    this.number, {
    required this.rows,
    required this.cols,
    required this.lowestContrast,
  });

  final int number;
  final int rows;
  final int cols;

  /// Contrast of the pack's last level. Bigger grids need more contrast to
  /// keep their tiles distinguishable.
  final double lowestContrast;

  int get firstLevel => (number - 1) * levelsPerPack;

  String get sizeLabel => '$cols × $rows';
}

const levelPacks = [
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

const int levelCount = 120;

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
  return LevelSpec(
    index: index,
    rows: pack.rows,
    cols: pack.cols,
    anchors: _anchorsWithinPack[step],
    seed: index + 1,
    contrast: 1 - (1 - pack.lowestContrast) * step / (levelsPerPack - 1),
  );
}
