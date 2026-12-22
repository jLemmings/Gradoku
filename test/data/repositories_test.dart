import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/prefs_repositories.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  group('progress', () {
    test('is empty on first launch', () async {
      final progress = await PrefsProgressRepository(prefs).load();
      expect(progress.currentLevel, 0);
      expect(progress.results, isEmpty);
    });

    test('is restored after saving', () async {
      await PrefsProgressRepository(prefs).save(
        const Progress(
          currentLevel: 12,
          results: {11: LevelResult(stars: 2, moves: 31)},
        ),
      );
      final loaded = await PrefsProgressRepository(prefs).load();
      expect(loaded.currentLevel, 12);
      expect(loaded.results.keys, [11]);
      expect(loaded.results[11]!.stars, 2);
      expect(loaded.results[11]!.moves, 31);
    });

    for (final damaged in [
      'not json',
      '[]',
      '{}',
      '{"currentLevel":"x","results":{}}',
      '{"currentLevel":1,"results":{"one":{"stars":1,"moves":1}}}',
      '{"currentLevel":1,"results":{"1":null}}',
    ]) {
      test('starts fresh when the saved data is $damaged', () async {
        await prefs.setString('progress.v2', damaged);
        final progress = await PrefsProgressRepository(prefs).load();
        expect(progress.currentLevel, 0);
        expect(progress.results, isEmpty);
      });
    }
  });

  test('progress from before syncing is carried over', () async {
    await prefs.setString(
      'progress.v1',
      '{"currentLevel":2,"results":{"1":{"stars":3,"moves":7}}}',
    );
    final progress = await PrefsProgressRepository(prefs).load();
    expect(progress.currentLevel, 2);
    expect(progress.results[1], const LevelResult(stars: 3, moves: 7));
    expect(progress.resets, 0);
    expect(progress.owner, isNull);

    // From then on, only the new copy counts.
    await PrefsProgressRepository(prefs)
        .save(const Progress(resets: 2, owner: 'ann'));
    final saved = await PrefsProgressRepository(prefs).load();
    expect(saved.results, isEmpty);
    expect(saved.resets, 2);
    expect(saved.owner, 'ann');
  });

  group('settings', () {
    test('have defaults on first launch', () async {
      final settings = await PrefsSettingsRepository(prefs).load();
      expect(settings.toJson(), const Settings().toJson());
    });

    test('are restored after saving', () async {
      const changed = Settings(
        haptics: false,
        markCorrect: false,
        tileNumbers: true,
        reduceMotion: true,
      );
      await PrefsSettingsRepository(prefs).save(changed);
      final loaded = await PrefsSettingsRepository(prefs).load();
      expect(loaded.toJson(), changed.toJson());
    });

    test('keep good values when others are missing or damaged', () async {
      await prefs.setString(
        'settings.v1',
        '{"haptics":"yes","tileNumbers":true}',
      );
      final settings = await PrefsSettingsRepository(prefs).load();
      expect(settings.haptics, isTrue);
      expect(settings.tileNumbers, isTrue);
    });
  });
}
