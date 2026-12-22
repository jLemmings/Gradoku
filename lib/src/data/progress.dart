/// The best result on one level.
class LevelResult {
  const new({required this.stars, required this.moves});

  final int stars;
  final int moves;
}

/// Everything saved about the player's progress. Immutable.
class Progress {
  const new({this.currentLevel = 0, this.results = const {}});

  /// Throws a [FormatException] or [TypeError] if [json] is malformed.
  factory fromJson(Map<String, dynamic> json) => Progress(
    currentLevel: json['currentLevel'] as int,
    results: {
      for (final MapEntry(:key, :value)
          in (json['results'] as Map<String, dynamic>).entries)
        int.parse(key): LevelResult(
          stars: (value as Map<String, dynamic>)['stars'] as int,
          moves: value['moves'] as int,
        ),
    },
  );

  /// Zero-based index of the level the app opens on.
  final int currentLevel;

  /// Best results by zero-based level index. Only solved levels are present.
  final Map<int, LevelResult> results;

  Map<String, dynamic> toJson() => {
    'currentLevel': currentLevel,
    'results': {
      for (final MapEntry(:key, :value) in results.entries)
        '$key': {'stars': value.stars, 'moves': value.moves},
    },
  };
}
