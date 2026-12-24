import 'dart:async';

import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/home/home_screen.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class GradokuApp extends StatefulWidget {
  const new({
    required this.progress,
    required this.settings,
    this.sync,
    this.leaderboard,
    this.buildInfo = BuildInfo.current,
    super.key,
  });

  final ProgressController progress;
  final SettingsController settings;

  /// Null where syncing isn't available.
  final SyncController? sync;

  /// Null where it isn't available. It needs [sync].
  final LeaderboardController? leaderboard;
  final BuildInfo buildInfo;

  @override
  State<GradokuApp> createState() => _GradokuAppState();
}

class _GradokuAppState extends State<GradokuApp> {
  late final _game = GameController(widget.progress);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // Another device may have been used in the meantime.
      onResume: _sync,
      onHide: () => widget.sync?.flush(),
    );
    _sync();
  }

  void _sync() => unawaited(widget.sync?.sync());

  @override
  void dispose() {
    _lifecycle.dispose();
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Gradoku',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: HomeScreen(
      game: _game,
      settings: widget.settings,
      sync: widget.sync,
      leaderboard: widget.leaderboard,
      buildInfo: widget.buildInfo,
    ),
  );
}
