import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The best result on one level.
@immutable
class LevelResult {
  const new({required this.stars, required this.moves});

  final int stars;
  final int moves;

  /// The best of both results. Stars and moves may come from different games.
  LevelResult best(LevelResult? other) => other == null
      ? this
      : LevelResult(
          stars: math.max(stars, other.stars),
          moves: math.min(moves, other.moves),
        );

  @override
  bool operator ==(Object other) =>
      other is LevelResult && other.stars == stars && other.moves == moves;

  @override
  int get hashCode => Object.hash(stars, moves);
}

/// Everything saved about the player's progress. Immutable.
class Progress {
  const new({
    this.currentLevel = 0,
    this.results = const {},
    this.resets = 0,
    this.owner,
  });

  /// Throws a [FormatException] or [TypeError] if [json] is malformed.
  factory fromJson(Map<String, dynamic> json) => Progress(
    currentLevel: json['currentLevel'] as int,
    results: resultsFromJson(json['results'] as Map<String, dynamic>),
    // Missing from data saved before syncing existed.
    resets: json['resets'] as int? ?? 0,
    owner: json['owner'] as String?,
  );

  /// Zero-based index of the level played last.
  final int currentLevel;

  /// Best results by zero-based level index. Only solved levels are present.
  final Map<int, LevelResult> results;

  /// How often the player has erased the progress of their account.
  ///
  /// Results from before the latest reset are out of date. Without this, a
  /// device that missed the reset would bring them all back.
  final int resets;

  /// Id of the account this progress was last synced with, if any.
  final String? owner;

  Progress copyWith({
    int? currentLevel,
    Map<int, LevelResult>? results,
    String? owner,
  }) => Progress(
    currentLevel: currentLevel ?? this.currentLevel,
    results: results ?? this.results,
    resets: resets,
    owner: owner ?? this.owner,
  );

  /// Combines two copies of the same account's progress. If one was reset
  /// more often, only that one counts.
  Progress merge(Progress other) {
    if (other.resets == resets) return join(other);
    final newer = other.resets > resets ? other : this;
    return Progress(
      currentLevel: currentLevel,
      results: newer.results,
      resets: newer.resets,
      owner: owner,
    );
  }

  /// Adds the results of [other], whose resets had nothing to do with this
  /// progress.
  Progress join(Progress other) => Progress(
    currentLevel: currentLevel,
    results: {
      ...results,
      for (final MapEntry(:key, :value) in other.results.entries)
        key: value.best(results[key]),
    },
    resets: math.max(resets, other.resets),
    owner: owner,
  );

  /// Whether both hold the same results. Ignores what is never synced.
  bool hasSameResults(Progress other) =>
      resets == other.resets && mapEquals(results, other.results);

  Map<String, dynamic> toJson() => {
    'currentLevel': currentLevel,
    'results': resultsToJson(results),
    'resets': resets,
    'owner': owner,
  };

  static Map<int, LevelResult> resultsFromJson(Map<String, dynamic> json) => {
    for (final MapEntry(:key, :value) in json.entries)
      int.parse(key): LevelResult(
        stars: (value as Map<String, dynamic>)['stars'] as int,
        moves: value['moves'] as int,
      ),
  };

  static Map<String, dynamic> resultsToJson(Map<int, LevelResult> results) => {
    for (final MapEntry(:key, :value) in results.entries)
      '$key': {'stars': value.stars, 'moves': value.moves},
  };
}
