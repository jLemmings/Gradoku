import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/seeded_random.dart';

void main() {
  test('repeats its sequence for the same seed', () {
    final a = SeededRandom(42);
    final b = SeededRandom(42);
    expect(
      List.generate(20, (_) => a.nextDouble()),
      List.generate(20, (_) => b.nextDouble()),
    );
  });

  test('differs between neighbouring seeds', () {
    final firsts = {for (var s = 0; s < 50; s++) SeededRandom(s).nextDouble()};
    expect(firsts, hasLength(50));
  });

  test('stays in range and covers it', () {
    final random = SeededRandom(1);
    final counts = List.filled(6, 0);
    for (var i = 0; i < 6000; i++) {
      counts[random.nextInt(6)]++;
      expect(random.between(2, 3), inInclusiveRange(2, 3));
    }
    expect(counts, everyElement(inInclusiveRange(850, 1150)));
  });

  test('copes with the one seed that maps to a stuck state', () {
    // 896796100 * 7919 + 104729 is a multiple of 2^31 - 1.
    final random = SeededRandom(896796100);
    expect(random.nextDouble(), isNot(random.nextDouble()));
  });
}
