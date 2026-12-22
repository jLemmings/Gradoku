/// The player's preferences. Immutable.
class Settings {
  const new({
    this.haptics = true,
    this.markCorrect = true,
    this.tileNumbers = false,
    this.reduceMotion = false,
  });

  /// Missing or malformed values fall back to their defaults.
  factory fromJson(Map<String, dynamic> json) {
    const defaults = Settings();
    bool read(String key, {required bool fallback}) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    return Settings(
      haptics: read('haptics', fallback: defaults.haptics),
      markCorrect: read('markCorrect', fallback: defaults.markCorrect),
      tileNumbers: read('tileNumbers', fallback: defaults.tileNumbers),
      reduceMotion: read('reduceMotion', fallback: defaults.reduceMotion),
    );
  }

  final bool haptics;

  /// Show a small mark on tiles that are in the right place.
  final bool markCorrect;

  /// Assist mode: number the tiles so the game doesn't rely on colour alone.
  final bool tileNumbers;
  final bool reduceMotion;

  Settings copyWith({
    bool? haptics,
    bool? markCorrect,
    bool? tileNumbers,
    bool? reduceMotion,
  }) => Settings(
    haptics: haptics ?? this.haptics,
    markCorrect: markCorrect ?? this.markCorrect,
    tileNumbers: tileNumbers ?? this.tileNumbers,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );

  Map<String, dynamic> toJson() => {
    'haptics': haptics,
    'markCorrect': markCorrect,
    'tileNumbers': tileNumbers,
    'reduceMotion': reduceMotion,
  };
}
