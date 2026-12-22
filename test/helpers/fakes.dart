import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/progress_repository.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/data/settings_repository.dart';

class FakeProgressRepository implements ProgressRepository {
  new([this.saved = const Progress()]);

  Progress saved;

  @override
  Future<Progress> load() async => saved;

  @override
  Future<void> save(Progress progress) async => saved = progress;
}

class FakeSettingsRepository implements SettingsRepository {
  new([this.saved = const Settings()]);

  Settings saved;

  @override
  Future<Settings> load() async => saved;

  @override
  Future<void> save(Settings settings) async => saved = settings;
}

/// Progress with the first [count] levels solved.
Progress solvedUpTo(int count, {int stars = 3, int moves = 20}) => Progress(
  currentLevel: count,
  results: {
    for (var i = 0; i < count; i++) i: LevelResult(stars: stars, moves: moves),
  },
);
