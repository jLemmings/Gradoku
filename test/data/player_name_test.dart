import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/domain/seeded_random.dart';

void main() {
  test('names are a colour and an animal', () {
    const name = PlayerName(color: 8, animal: 26);
    expect(name.label, 'Coral Otter');
    expect(name.argb, 0xFFFF7F62);
    expect(name, const PlayerName(color: 8, animal: 26));
    expect(name.hashCode, const PlayerName(color: 8, animal: 26).hashCode);
    expect(name, isNot(const PlayerName(color: 8, animal: 27)));
  });

  test('words this version does not know are no problem', () {
    for (final name in const [
      PlayerName(color: 999, animal: 0),
      PlayerName(color: 0, animal: 999),
    ]) {
      expect(name.label, 'Mystery player');
      expect(name.argb, isPositive);
    }
  });

  test('every word appears once and can come up', () {
    expect({
      for (final color in PlayerName.colors) color.$1,
    }, hasLength(PlayerName.colors.length));
    expect(PlayerName.animals.toSet(), hasLength(PlayerName.animals.length));
    final random = SeededRandom(1);
    final names = [for (var i = 0; i < 5000; i++) PlayerName.random(random)];
    expect({
      for (final name in names) name.color,
    }, hasLength(PlayerName.colors.length));
    expect({
      for (final name in names) name.animal,
    }, hasLength(PlayerName.animals.length));
  });

  test('the security rules allow exactly these words and levels', () {
    final rules = File('firebase/firestore.rules').readAsStringSync();
    expect(rules, contains('data.color < ${PlayerName.colors.length}\n'));
    expect(rules, contains('data.animal < ${PlayerName.animals.length}\n'));
    expect(rules, contains('data.solved <= $levelCount\n'));
  });
}
