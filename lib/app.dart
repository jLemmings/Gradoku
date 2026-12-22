import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/ui/game/game_screen.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class GradokuApp extends StatefulWidget {
  const new({
    required this.progress,
    required this.settings,
    this.buildInfo = BuildInfo.current,
    super.key,
  });

  final ProgressController progress;
  final SettingsController settings;
  final BuildInfo buildInfo;

  @override
  State<GradokuApp> createState() => _GradokuAppState();
}

class _GradokuAppState extends State<GradokuApp> {
  late final _game = GameController(widget.progress);

  @override
  void dispose() {
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Gradoku',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: GameScreen(
      game: _game,
      settings: widget.settings,
      buildInfo: widget.buildInfo,
    ),
  );
}
