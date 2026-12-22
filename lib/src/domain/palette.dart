import 'dart:math' as math;

import 'package:gradoku/src/domain/color_math.dart';
import 'package:gradoku/src/domain/seeded_random.dart';

/// The four corner colours a level's gradient is blended from.
class GradientCorners {
  const new({
    required this.topLeft,
    required this.topRight,
    required this.bottomLeft,
    required this.bottomRight,
  });

  final OkLab topLeft;
  final OkLab topRight;
  final OkLab bottomLeft;
  final OkLab bottomRight;

  /// Colours of the solved board, row by row, as 0xAARRGGBB values.
  List<int> tileColors(int rows, int cols) => [
    for (var row = 0; row < rows; row++)
      for (var col = 0; col < cols; col++)
        _blend(col / (cols - 1), row / (rows - 1)).toArgb(),
  ];

  /// Pulls the corners towards their average. 1 leaves them unchanged.
  GradientCorners withContrast(double contrast) {
    final centre = _blend(0.5, 0.5);
    OkLab pull(OkLab corner) => OkLab.lerp(centre, corner, contrast);
    return GradientCorners(
      topLeft: pull(topLeft),
      topRight: pull(topRight),
      bottomLeft: pull(bottomLeft),
      bottomRight: pull(bottomRight),
    );
  }

  OkLab _blend(double x, double y) => OkLab.lerp(
    OkLab.lerp(topLeft, topRight, x),
    OkLab.lerp(bottomLeft, bottomRight, x),
    y,
  );
}

/// The difference between the two most similar colours in [colors].
double closestPairDistance(List<int> colors) {
  final labs = colors.map(OkLab.fromArgb).toList();
  var closest = double.infinity;
  for (var i = 0; i < labs.length; i++) {
    for (var j = i + 1; j < labs.length; j++) {
      closest = math.min(closest, labs[i].distanceTo(labs[j]));
    }
  }
  return closest;
}

/// Generates the solved tile colours for a level.
///
/// Tries palettes from the seed until every pair of tiles is at least
/// [tileDistance] apart, and falls back to the clearest one it found.
/// Without a [contrast], it then moves the colours together until the closest
/// pair is only just that far apart.
List<int> generateTileColors({
  required int seed,
  required int rows,
  required int cols,
  required double tileDistance,
  double? contrast,
  int maxAttempts = 60,
}) {
  final random = SeededRandom(seed);
  var best = <int>[];
  var bestDistance = -1.0;
  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    final corners = _randomCorners(random).withContrast(contrast ?? 1);
    final colors = corners.tileColors(rows, cols);
    final distance = closestPairDistance(colors);
    if (distance > bestDistance) {
      best = colors;
      bestDistance = distance;
    }
    if (distance >= tileDistance) {
      if (contrast != null) break;
      return _tighten(corners, rows, cols, distance, tileDistance);
    }
  }
  return best;
}

/// Lowers the contrast of [corners] until the closest tiles, now [distance]
/// apart, are about [target] apart and no closer.
List<int> _tighten(
  GradientCorners corners,
  int rows,
  int cols,
  double distance,
  double target,
) {
  // Distances shrink in step with the contrast, but rounding to screen colours
  // can bring a pair slightly too close.
  for (var contrast = target / distance; contrast < 1; contrast += 0.002) {
    final colors = corners.withContrast(contrast).tileColors(rows, cols);
    if (closestPairDistance(colors) >= target) return colors;
  }
  return corners.tileColors(rows, cols);
}

GradientCorners _randomCorners(SeededRandom random) {
  final hue = random.between(0, 360);
  final direction = random.nextBool() ? 1 : -1;
  final light = _vivid(random.between(0.88, 0.93), 0.13, hue);
  final sideA = _vivid(
    random.between(0.68, 0.78),
    0.17,
    hue + direction * random.between(50, 95),
  );
  final sideB = _vivid(
    random.between(0.62, 0.72),
    0.16,
    hue - direction * random.between(60, 105),
  );
  final dark = _vivid(
    random.between(0.38, 0.46),
    0.17,
    hue + direction * random.between(150, 210),
  );
  // The light corner can be any of the four.
  final (top, bottom) = random.nextBool()
      ? ((light, sideA), (sideB, dark))
      : ((sideB, dark), (light, sideA));
  final mirrored = random.nextBool();
  return GradientCorners(
    topLeft: mirrored ? top.$2 : top.$1,
    topRight: mirrored ? top.$1 : top.$2,
    bottomLeft: mirrored ? bottom.$2 : bottom.$1,
    bottomRight: mirrored ? bottom.$1 : bottom.$2,
  );
}

/// The colour with the highest chroma up to [chroma] that a screen can show.
OkLab _vivid(double lightness, double chroma, double hue) {
  var c = chroma;
  var color = OkLab.fromLch(lightness, c, hue);
  while (!color.isInGamut && c > 0) {
    c -= 0.005;
    color = OkLab.fromLch(lightness, math.max(c, 0), hue);
  }
  return color;
}
