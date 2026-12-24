import 'dart:async';
import 'dart:math' as math;

import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/app_sheets.dart';
import 'package:gradoku/src/ui/game/game_screen.dart';
import 'package:gradoku/src/ui/home/home_intro.dart';
import 'package:gradoku/src/ui/home/play_button.dart';
import 'package:gradoku/src/ui/leaderboard/leaderboard_screen.dart';
import 'package:gradoku/src/ui/levels/level_packs.dart';
import 'package:gradoku/src/ui/stars.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:gradoku/src/ui/top_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Where the app opens: what the game is, a play button and every level.
class HomeScreen extends StatefulWidget {
  const new({
    required this.game,
    required this.settings,
    required this.sync,
    required this.leaderboard,
    required this.buildInfo,
    super.key,
  });

  final GameController game;
  final SettingsController settings;

  /// Null where syncing isn't available.
  final SyncController? sync;

  /// Null where it isn't available. It needs [sync].
  final LeaderboardController? leaderboard;
  final BuildInfo buildInfo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _maxWidth = 840.0;
  static const _headingHeight = 64.0;

  final _scroll = ScrollController();
  final GlobalKey _introKey = GlobalKey();
  Level? _next;

  /// Whether the play button at the top has scrolled out of view.
  final ValueNotifier<bool> _playFloats = ValueNotifier(false);

  GameController get _game => widget.game;
  ProgressController get _progress => _game.progress;

  /// The next level to solve, generated once and not on every rebuild.
  Level get _nextLevel {
    final index = _progress.nextLevel;
    final cached = _next;
    if (cached != null && cached.index == index) return cached;
    return _next = Level.at(index);
  }

  double get _introHeight => _introKey.currentContext?.size?.height ?? 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(
      () => _playFloats.value = _scroll.offset > _introHeight,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    _playFloats.dispose();
    super.dispose();
  }

  /// Opens a level, or returns to it if it was left unfinished.
  void _open(int index) {
    if (_game.level.index != index || _game.isSolved) _game.loadLevel(index);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => GameScreen(
          game: _game,
          settings: widget.settings,
          sync: widget.sync,
          buildInfo: widget.buildInfo,
        ),
      ),
    );
  }

  void _openLeaderboard() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => LeaderboardScreen(
          leaderboard: widget.leaderboard!,
          sync: widget.sync!,
        ),
      ),
    );
  }

  void _playNext() => _open(_progress.nextLevel);

  void _scrollToNext(PackLayout layout) => _scroll.jumpTo(
    math.min(
      _introHeight + _headingHeight + layout.offsetOf(_progress.nextLevel),
      _scroll.position.maxScrollExtent,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: _progress,
        builder: (context, _) => Column(
          children: [
            TopBar(
              isDevBuild: widget.buildInfo.isDev,
              trailing: _progress.solvedCount == 0
                  ? null
                  : StarCount(progress: _progress),
              onLeaderboard: widget.leaderboard == null
                  ? null
                  : _openLeaderboard,
              onSettings: () => unawaited(
                showSettingsSheet(
                  context,
                  settings: widget.settings,
                  game: _game,
                  sync: widget.sync,
                ),
              ),
              onAbout: () =>
                  unawaited(showAboutSheet(context, widget.buildInfo)),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => _page(constraints.maxWidth),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _page(double width) {
    final margin = math.max<double>(20, (width - _maxWidth) / 2);
    final layout = PackLayout(width - margin * 2);
    final bottomInset = MediaQuery.paddingOf(context).bottom + 20;
    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Padding(
                      key: _introKey,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _intro(isWide: layout.width >= 560),
                    ),
                    SizedBox(height: _headingHeight, child: _heading(layout)),
                  ],
                ),
              ),
            ),
            SliverPadding(
              // Leaves room for the play button that floats over the list.
              padding: EdgeInsets.fromLTRB(
                margin,
                0,
                margin,
                bottomInset + PlayButton.height,
              ),
              sliver: LevelPacks(
                progress: _progress,
                layout: layout,
                highlighted: _progress.nextLevel,
                onSelected: _open,
              ),
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ValueListenableBuilder(
            valueListenable: _playFloats,
            builder: (context, floats, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: floats
                  ? _floatingPlay(margin, bottomInset)
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _intro({required bool isWide}) => _progress.solvedCount == 0
      ? WelcomeIntro(isWide: isWide, onPlay: _playNext)
      : NextLevelCard(
          level: _nextLevel,
          solved: _progress.solvedCount,
          isWide: isWide,
          onPlay: _playNext,
        );

  Widget _heading(PackLayout layout) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.4,
    child: Row(
      children: [
        const Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$levelCount levels',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        if (_progress.nextLevel >= levelsPerPack)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _scrollToNext(layout),
                child: Text('Go to level ${_progress.nextLevel + 1}'),
              ),
            ),
          ),
      ],
    ),
  );

  /// Keeps Play within reach once the one at the top has scrolled away.
  Widget _floatingPlay(double margin, double bottomInset) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x000F0F12), AppColors.background],
        stops: [0, 0.5],
      ),
    ),
    child: Padding(
      padding: EdgeInsets.fromLTRB(margin, 32, margin, bottomInset),
      child: PlayButton(
        label: 'Play level ${_progress.nextLevel + 1}',
        onPressed: _playNext,
      ),
    ),
  );
}
