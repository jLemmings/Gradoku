import 'dart:math' as math;

/// A colour in OKLab, a space where equal distances look equally different.
class OkLab {
  const new(this.lightness, this.a, this.b);

  factory fromLch(double lightness, double chroma, double hueDegrees) {
    final hue = hueDegrees * math.pi / 180;
    return OkLab(lightness, chroma * math.cos(hue), chroma * math.sin(hue));
  }

  /// Converts a 0xAARRGGBB value. Alpha is ignored.
  factory fromArgb(int argb) {
    final r = _toLinear((argb >> 16) & 0xFF);
    final g = _toLinear((argb >> 8) & 0xFF);
    final b = _toLinear(argb & 0xFF);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return OkLab(
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    );
  }

  /// The colour a fraction [t] of the way between two others.
  new lerp(OkLab from, OkLab to, double t)
    : this(
        from.lightness + (to.lightness - from.lightness) * t,
        from.a + (to.a - from.a) * t,
        from.b + (to.b - from.b) * t,
      );

  final double lightness;
  final double a;
  final double b;

  /// Perceptual difference (ΔE). About 0.02 is just noticeable.
  double distanceTo(OkLab other) {
    final dl = lightness - other.lightness;
    final da = a - other.a;
    final db = b - other.b;
    return math.sqrt(dl * dl + da * da + db * db);
  }

  /// Whether sRGB can show this colour without clipping.
  bool get isInGamut {
    const tolerance = 0.0005;
    return _linearRgb.every((c) => c >= -tolerance && c <= 1 + tolerance);
  }

  /// Opaque 0xAARRGGBB value, clipped to sRGB.
  int toArgb() {
    final rgb = _linearRgb;
    return 0xFF000000 |
        (_fromLinear(rgb[0]) << 16) |
        (_fromLinear(rgb[1]) << 8) |
        _fromLinear(rgb[2]);
  }

  List<double> get _linearRgb {
    final l = _cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
    final m = _cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
    final s = _cube(lightness - 0.0894841775 * a - 1.2914855480 * b);
    return [
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ];
  }

  static double _cube(double x) => x * x * x;

  static double _cbrt(double x) => math.pow(x, 1 / 3).toDouble();

  static double _toLinear(int channel) {
    final c = channel / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static int _fromLinear(double value) {
    final c = value.clamp(0.0, 1.0);
    final srgb = c <= 0.0031308
        ? 12.92 * c
        : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
    return (srgb * 255).round();
  }
}
