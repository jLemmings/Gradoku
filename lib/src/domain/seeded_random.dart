/// A small seeded generator (Park-Miller).
///
/// `dart:math`'s `Random(seed)` may change its sequence between SDK releases,
/// which would silently change every level. This one never will, and its
/// intermediate values stay below 2^53 so it gives the same result on the web.
class SeededRandom {
  new(int seed) : _state = (seed.abs() * 7919 + 104729) % _modulus {
    if (_state == 0) _state = 1;
    // Nearby seeds start out correlated, so discard the first few values.
    for (var i = 0; i < 8; i++) {
      _next();
    }
  }

  static const _modulus = 2147483647;
  int _state;

  int _next() => _state = _state * 48271 % _modulus;

  /// A value in [0, 1).
  double nextDouble() => (_next() - 1) / (_modulus - 1);

  /// A value in [0, max).
  int nextInt(int max) => (nextDouble() * max).floor();

  bool nextBool() => nextDouble() < 0.5;

  double between(double min, double max) => min + (max - min) * nextDouble();
}
