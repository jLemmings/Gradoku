import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/app_sheets.dart';
import 'package:gradoku/src/ui/game/game_board.dart';
import 'package:gradoku/src/ui/game/game_hud.dart';
import 'package:gradoku/src/ui/game/win_panel.dart';
import 'package:gradoku/src/ui/levels/level_list.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:gradoku/src/ui/top_bar.dart';
import 'package:material_ui/material_ui.dart';

/// The level being played, with the level list a swipe away.
///
/// On wide windows the level list is a side panel instead of a sheet.
class GameScreen extends StatefulWidget {
  const new({
    required this.game,
    required this.settings,
    required this.sync,
    required this.buildInfo,
    super.key,
  });

  final GameController game;
  final SettingsController settings;

  /// Null where syncing isn't available.
  final SyncController? sync;
  final BuildInfo buildInfo;

  static const sidePanelBreakpoint = 900.0;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _panelScroll = ScrollController();
  bool _panelOpen = true;

  /// Whether a sheet or menu covers the game.
  bool _covered = false;

  GameController get _game => widget.game;

  bool get _isWide =>
      MediaQuery.sizeOf(context).width >= GameScreen.sidePanelBreakpoint;

  @override
  void dispose() {
    _panelScroll.dispose();
    super.dispose();
  }

  void _play(MoveResult Function() move) {
    final result = move();
    if (!widget.settings.value.haptics) return;
    switch (result) {
      case MoveResult.selected || MoveResult.deselected:
        unawaited(HapticFeedback.selectionClick());
      case MoveResult.swapped:
        unawaited(HapticFeedback.lightImpact());
      case MoveResult.solved:
        unawaited(HapticFeedback.heavyImpact());
      case MoveResult.ignored:
        break;
    }
  }

  Future<void> _cover(Future<void> Function() showSheet) async {
    setState(() => _covered = true);
    await showSheet();
    if (mounted) setState(() => _covered = false);
  }

  void _toggleLevels() {
    if (_isWide) {
      setState(() => _panelOpen = !_panelOpen);
    } else if (!_covered) {
      unawaited(
        _cover(
          () => showAppSheet(
            context,
            (context) => DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              maxChildSize: 0.95,
              builder: (context, scroll) => LevelList(
                game: _game,
                controller: scroll,
                onSelected: (index) {
                  Navigator.pop(context);
                  _game.loadLevel(index);
                },
              ),
            ),
          ),
        ),
      );
    }
  }

  void _showSettings() => unawaited(
    _cover(
      () => showSettingsSheet(
        context,
        settings: widget.settings,
        game: _game,
        sync: widget.sync,
      ),
    ),
  );

  void _showAbout() =>
      unawaited(_cover(() => showAboutSheet(context, widget.buildInfo)));

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _game.undo,
      const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _game.undo,
      const SingleActivator(LogicalKeyboardKey.keyL): _toggleLevels,
    },
    child: Focus(
      autofocus: true,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              _game,
              _game.progress,
              widget.settings,
            ]),
            builder: (context, _) => Column(
              children: [
                TopBar(
                  isDevBuild: widget.buildInfo.isDev,
                  trailing: Text(
                    'Level ${_game.level.number}',
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.muted,
                      fontFeatures: numberFeatures,
                    ),
                  ),
                  onBack: () => Navigator.pop(context),
                  onRestart: _game.restart,
                  onSettings: _showSettings,
                  onAbout: _showAbout,
                  onMenuToggled: (open) => setState(() => _covered = open),
                ),
                Expanded(child: _body()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body() {
    if (!_isWide || !_panelOpen) return _stage(showLevelsButton: true);
    return Row(
      children: [
        Expanded(child: _stage(showLevelsButton: false)),
        SizedBox(
          width: 400,
          child: Material(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: LevelList(
                game: _game,
                controller: _panelScroll,
                onSelected: _game.loadLevel,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stage({required bool showLevelsButton}) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final isShort = size.height < 480 && size.width > size.height;
      return isShort
          ? _shortStage(size, showLevelsButton: showLevelsButton)
          : _tallStage(size, showLevelsButton: showLevelsButton);
    },
  );

  static const _margin = 16.0;
  static const _detailsHeight = 208.0;
  static const _levelsButtonHeight = 64.0;

  /// Board with the details underneath.
  ///
  /// The details area keeps its height when the win panel replaces the move
  /// count, so the board doesn't move at the moment of winning.
  Widget _tallStage(Size size, {required bool showLevelsButton}) {
    const labelHeight = 40.0;
    const gap = 16.0;
    final reserved =
        labelHeight +
        gap +
        _detailsHeight +
        (showLevelsButton ? _levelsButtonHeight : _margin);
    final board = fitBoard(
      _game.board,
      Size(
        math.min(size.width - _margin * 2, 720),
        math.max(size.height - reserved, 80),
      ),
    );
    final detailsWidth = math.max(
      board.width,
      math.min(size.width - _margin * 2, 280),
    );
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              clipBehavior: Clip.none,
              child: Column(
                children: [
                  SizedBox(height: labelHeight, child: _packLabel()),
                  SizedBox.fromSize(size: board, child: _board()),
                  const SizedBox(height: gap),
                  SizedBox(
                    width: detailsWidth.toDouble(),
                    height: _detailsHeight,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: _details(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showLevelsButton) _LevelsButton(onOpen: _toggleLevels),
      ],
    );
  }

  /// Board with the details beside it, for phones in landscape.
  Widget _shortStage(Size size, {required bool showLevelsButton}) {
    final board = fitBoard(
      _game.board,
      Size(size.width * 0.55, size.height - _margin * 2),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.fromSize(size: board, child: _board()),
        const SizedBox(width: _margin * 2),
        SizedBox(
          width: 260,
          child: Column(
            children: [
              SizedBox(height: 40, child: _packLabel()),
              Expanded(child: Center(child: _details())),
              if (showLevelsButton) _LevelsButton(onOpen: _toggleLevels),
            ],
          ),
        ),
      ],
    );
  }

  Widget _packLabel() {
    final pack = packOf(_game.level.index);
    return Center(
      child: Text(
        'Pack ${pack.number} · ${pack.sizeLabel}',
        style: const TextStyle(fontSize: 14, color: AppColors.muted),
      ),
    );
  }

  Widget _board() => GameBoard(
    level: _game.level,
    board: _game.board,
    selected: _game.selected,
    settings: widget.settings.value,
    onTap: (position) => _play(() => _game.tap(position)),
    onSwap: (from, to) => _play(() => _game.swap(from, to)),
  );

  Widget _details() => _game.isSolved
      ? WinPanel(
          key: ValueKey(_game.level.index),
          moves: _game.moves,
          perfectMoves: _game.level.perfectMoves,
          stars: _game.stars,
          nextLevelNumber: _game.hasNextLevel ? _game.level.number + 1 : null,
          paused: _covered,
          onReplay: _game.restart,
          onNext: _game.nextLevel,
        )
      : GameHud(
          moves: _game.moves,
          best: _game.progress.resultOf(_game.level.index)?.moves,
          onUndo: _game.canUndo ? _game.undo : null,
        );
}

/// Opens the level list by swiping up or tapping.
class _LevelsButton extends StatelessWidget {
  const new({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragEnd: (details) {
      if ((details.primaryVelocity ?? 0) < 0) onOpen();
    },
    child: SizedBox(
      width: double.infinity,
      height: _GameScreenState._levelsButtonHeight,
      child: TextButton(
        onPressed: onOpen,
        style: TextButton.styleFrom(foregroundColor: AppColors.muted),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0x40FFFFFF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            const Flexible(child: FittedBox(child: Text('Levels'))),
          ],
        ),
      ),
    ),
  );
}
