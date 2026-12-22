import 'dart:convert';

import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/progress_repository.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsProgressRepository implements ProgressRepository {
  new(
    this._prefs, {
    this.key = 'progress.v2',
    this.previousKey = 'progress.v1',
  });

  final SharedPreferencesAsync _prefs;
  final String key;

  /// Where versions without syncing saved. Read once, then left alone.
  final String previousKey;

  @override
  Future<Progress> load() async {
    final saved =
        await _prefs.getString(key) ?? await _prefs.getString(previousKey);
    return _decode<Progress>(saved, Progress.fromJson) ?? const Progress();
  }

  @override
  Future<void> save(Progress progress) =>
      _prefs.setString(key, jsonEncode(progress.toJson()));
}

class PrefsSettingsRepository implements SettingsRepository {
  new(this._prefs, {this.key = 'settings.v1'});

  final SharedPreferencesAsync _prefs;
  final String key;

  @override
  Future<Settings> load() async {
    final saved = await _prefs.getString(key);
    return _decode<Settings>(saved, Settings.fromJson) ?? const Settings();
  }

  @override
  Future<void> save(Settings settings) =>
      _prefs.setString(key, jsonEncode(settings.toJson()));
}

/// Returns null for missing or damaged data, so the app can always start.
T? _decode<T>(String? source, T Function(Map<String, dynamic>) fromJson) {
  if (source == null) return null;
  try {
    return fromJson(jsonDecode(source) as Map<String, dynamic>);
  } on FormatException {
    return null;
    // Valid JSON of the wrong shape fails its casts.
    // ignore: avoid_catching_errors
  } on TypeError {
    return null;
  }
}
