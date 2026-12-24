import 'package:flutter/foundation.dart';
import 'package:gradoku/src/domain/seeded_random.dart';

/// What a player is called on the leaderboard: a colour and an animal.
///
/// Players choose from these words and never type, so no name can be offensive
/// or give away who someone is. Only the two numbers are stored, and
/// `firebase/firestore.rules` checks their range. Never reorder or remove
/// words, or players' names change. Add new ones at the end, and raise the
/// range in the rules first.
@immutable
class PlayerName {
  const new({required this.color, required this.animal});

  factory random(SeededRandom random) => PlayerName(
    color: random.nextInt(colors.length),
    animal: random.nextInt(animals.length),
  );

  /// Index into [colors].
  final int color;

  /// Index into [animals].
  final int animal;

  /// Whether this version of the app has the words for it. A newer one may
  /// have more.
  bool get isKnown => color < colors.length && animal < animals.length;

  String get label =>
      isKnown ? '${colors[color].$1} ${animals[animal]}' : 'Mystery player';

  /// The colour as 0xAARRGGBB.
  int get argb => isKnown ? colors[color].$2 : 0xFF9B98A3;

  @override
  bool operator ==(Object other) =>
      other is PlayerName && other.color == color && other.animal == animal;

  @override
  int get hashCode => Object.hash(color, animal);

  static const colors = [
    ('Amber', 0xFFFFBF3C),
    ('Apricot', 0xFFFBB982),
    ('Azure', 0xFF3E9BFF),
    ('Blush', 0xFFF2A7B5),
    ('Bronze', 0xFFCD8544),
    ('Cherry', 0xFFDE3163),
    ('Cobalt', 0xFF3F62D0),
    ('Copper', 0xFFC8703F),
    ('Coral', 0xFFFF7F62),
    ('Crimson', 0xFFDC2B46),
    ('Cyan', 0xFF2FD0DC),
    ('Emerald', 0xFF35B872),
    ('Fuchsia', 0xFFE345C1),
    ('Golden', 0xFFF1C232),
    ('Indigo', 0xFF6A5BE0),
    ('Ivory', 0xFFF6F0DC),
    ('Jade', 0xFF2BA77C),
    ('Lavender', 0xFFBBA5F0),
    ('Lemon', 0xFFFAE74B),
    ('Lilac', 0xFFCFA2D8),
    ('Lime', 0xFFB4DE3C),
    ('Magenta', 0xFFD6319F),
    ('Mint', 0xFF98E8C1),
    ('Olive', 0xFF9A9A3A),
    ('Peach', 0xFFFFCBA4),
    ('Plum', 0xFFA2559C),
    ('Ruby', 0xFFD81E5B),
    ('Saffron', 0xFFF4A72C),
    ('Scarlet', 0xFFFF3B2F),
    ('Teal', 0xFF1F9E9A),
    ('Turquoise', 0xFF40D3C0),
    ('Violet', 0xFF9457EB),
  ];

  static const animals = [
    'Badger',
    'Bear',
    'Beaver',
    'Bison',
    'Crane',
    'Deer',
    'Dolphin',
    'Falcon',
    'Finch',
    'Fox',
    'Gecko',
    'Hare',
    'Hedgehog',
    'Heron',
    'Ibex',
    'Jaguar',
    'Kestrel',
    'Koala',
    'Lark',
    'Lemur',
    'Lynx',
    'Marmot',
    'Marten',
    'Moose',
    'Newt',
    'Octopus',
    'Otter',
    'Owl',
    'Panda',
    'Pelican',
    'Penguin',
    'Puffin',
    'Raven',
    'Robin',
    'Salmon',
    'Seal',
    'Squirrel',
    'Swan',
    'Tortoise',
    'Wolf',
  ];
}
