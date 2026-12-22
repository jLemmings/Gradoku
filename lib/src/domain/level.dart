import 'package:gradoku/src/domain/board.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/domain/level_spec.dart';
import 'package:gradoku/src/domain/palette.dart';
import 'package:gradoku/src/domain/scoring.dart';
import 'package:gradoku/src/domain/seeded_random.dart';
import 'package:gradoku/src/domain/shuffler.dart';

/// A generated, playable level.
class Level {
  new _({required this.spec, required this.colors, required this.start})
    : perfectMoves = minSwaps(start);

  factory generate(LevelSpec spec) => Level._(
    spec: spec,
    colors: levelColors(spec),
    start: shuffleBoard(
      Board.solved(
        rows: spec.rows,
        cols: spec.cols,
        anchors: spec.anchors.positions(spec.rows, spec.cols),
      ),
      SeededRandom(spec.seed),
    ),
  );

  factory at(int index) => Level.generate(levelSpecAt(index));

  final LevelSpec spec;

  /// Colour of each tile, indexed by tile (its solved position).
  final List<int> colors;
  final Board start;
  final int perfectMoves;

  int get index => spec.index;

  int get number => spec.index + 1;
}

/// The solved colours of a level.
List<int> levelColors(LevelSpec spec) => generateTileColors(
  seed: spec.seed,
  rows: spec.rows,
  cols: spec.cols,
  tileDistance: spec.tileDistance,
  contrast: spec.contrast,
);
