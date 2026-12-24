import 'package:flutter/widgets.dart';
import 'package:gradoku/app.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/firebase/connect_sync.dart';
import 'package:gradoku/src/data/firebase/firebase_config.dart';
import 'package:gradoku/src/data/prefs_repositories.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = SharedPreferencesAsync();
  final (progress, settings) = await (
    ProgressController.load(PrefsProgressRepository(prefs)),
    SettingsController.load(PrefsSettingsRepository(prefs)),
  ).wait;
  final online = await connectSync(
    progress,
    firebaseConfigFor(BuildInfo.current),
  );
  runApp(
    GradokuApp(
      progress: progress,
      settings: settings,
      sync: online?.sync,
      leaderboard: online?.leaderboard,
    ),
  );
}
