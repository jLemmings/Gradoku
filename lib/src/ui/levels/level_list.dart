import 'dart:math' as math;

import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/ui/levels/level_packs.dart';
import 'package:gradoku/src/ui/stars.dart';
import 'package:material_ui/material_ui.dart';

/// The levels beside or over the board. Starts scrolled to the current pack.
class LevelList extends StatefulWidget {
  const new({
    required this.game,
    required this.controller,
    required this.onSelected,
    super.key,
  });

  final GameController game;
  final ScrollController controller;
  final ValueChanged<int> onSelected;

  @override
  State<LevelList> createState() => _LevelListState();
}

class _LevelListState extends State<LevelList> {
  static const _margin = 20.0;

  PackLayout _layout = const PackLayout(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrentPack());
  }

  void _showCurrentPack() {
    if (!mounted || !widget.controller.hasClients) return;
    widget.controller.jumpTo(
      math.min(
        _layout.offsetOf(widget.game.level.index),
        widget.controller.position.maxScrollExtent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.game, widget.game.progress]),
    builder: (context, _) => Column(
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_margin, 0, _margin, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Levels',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                  ),
                ),
                StarCount(progress: widget.game.progress),
              ],
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _layout = PackLayout(constraints.maxWidth - _margin * 2);
              return CustomScrollView(
                controller: widget.controller,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: _margin),
                    sliver: LevelPacks(
                      progress: widget.game.progress,
                      layout: _layout,
                      highlighted: widget.game.level.index,
                      onSelected: widget.onSelected,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
