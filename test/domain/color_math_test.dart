import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/color_math.dart';

void main() {
  // Reference values from Björn Ottosson's OKLab definition.
  for (final (name, argb, l, a, b) in [
    ('white', 0xFFFFFFFF, 1.0, 0.0, 0.0),
    ('black', 0xFF000000, 0.0, 0.0, 0.0),
    ('red', 0xFFFF0000, 0.62796, 0.22486, 0.12585),
    ('green', 0xFF00FF00, 0.86644, -0.23389, 0.17950),
    ('blue', 0xFF0000FF, 0.45201, -0.03246, -0.31153),
  ]) {
    test('converts $name to its known OKLab value', () {
      final lab = OkLab.fromArgb(argb);
      expect(lab.lightness, closeTo(l, 0.0005));
      expect(lab.a, closeTo(a, 0.0005));
      expect(lab.b, closeTo(b, 0.0005));
    });
  }

  test('survives a round trip for colours across sRGB', () {
    for (var r = 0; r < 256; r += 51) {
      for (var g = 0; g < 256; g += 51) {
        for (var b = 0; b < 256; b += 51) {
          final argb = 0xFF000000 | r << 16 | g << 8 | b;
          expect(OkLab.fromArgb(argb).toArgb(), argb);
        }
      }
    }
  });

  test('fromLch places the hue on the a and b axes', () {
    final atZero = OkLab.fromLch(0.5, 0.1, 0);
    final atNinety = OkLab.fromLch(0.5, 0.1, 90);
    expect(atZero.a, closeTo(0.1, 1e-9));
    expect(atZero.b, closeTo(0, 1e-9));
    expect(atNinety.a, closeTo(0, 1e-9));
    expect(atNinety.b, closeTo(0.1, 1e-9));
  });

  test('lerp returns the ends and the middle', () {
    const from = OkLab(0.2, -0.1, 0);
    const to = OkLab(0.8, 0.1, 0.2);
    expect(OkLab.lerp(from, to, 0).distanceTo(from), closeTo(0, 1e-9));
    expect(OkLab.lerp(from, to, 1).distanceTo(to), closeTo(0, 1e-9));
    expect(
      OkLab.lerp(from, to, 0.5).distanceTo(const OkLab(0.5, 0, 0.1)),
      closeTo(0, 1e-9),
    );
  });

  test('distance is the straight-line distance', () {
    expect(
      const OkLab(0, 0, 0).distanceTo(const OkLab(0.2, 0.3, 0.6)),
      closeTo(0.7, 1e-9),
    );
  });

  test('knows which colours a screen can show', () {
    expect(OkLab.fromArgb(0xFFFF0000).isInGamut, isTrue);
    expect(OkLab.fromLch(0.9, 0.35, 270).isInGamut, isFalse);
  });

  test('clips colours a screen cannot show', () {
    expect(const OkLab(1.5, 0, 0).toArgb(), 0xFFFFFFFF);
    expect(const OkLab(-1, 0, 0).toArgb(), 0xFF000000);
  });
}
