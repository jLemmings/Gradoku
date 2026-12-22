import 'dart:math' as math;

import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/ui/levels/level_thumb.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Every level, grouped by pack. Starts scrolled to the current pack.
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
  static const _spacing = 10.0;
  static const _packHeaderHeight = 40.0;
  static const _packGap = 20.0;

  double _packExtent = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrentPack());
  }

  void _showCurrentPack() {
    if (!mounted || !widget.controller.hasClients) return;
    final packIndex = packOf(widget.game.level.index).number - 1;
    widget.controller.jumpTo(
      math.min(
        packIndex * _packExtent,
        widget.controller.position.maxScrollExtent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.game, widget.game.progress]),
    // Rows have a fixed height so the list can open at the right pack, which
    // limits how far their text can grow.
    builder: (context, _) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Column(
        children: [
          _Header(
            stars: widget.game.progress.totalStars,
            available: widget.game.progress.availableStars,
          ),
          Expanded(child: LayoutBuilder(builder: _packs)),
        ],
      ),
    ),
  );

  Widget _packs(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth - _margin * 2;
    // Five or ten across, so a pack of ten always fills its rows.
    final columns = width >= 560 ? levelsPerPack : levelsPerPack ~/ 2;
    final thumb = (width - _spacing * (columns - 1)) / columns;
    final rowExtent = thumb + LevelThumb.captionHeight;
    final rows = levelsPerPack ~/ columns;
    final gridHeight = rows * rowExtent + (rows - 1) * _spacing;
    _packExtent = _packHeaderHeight + gridHeight + _packGap;
    return ListView.builder(
      controller: widget.controller,
      padding: const EdgeInsets.symmetric(horizontal: _margin),
      itemCount: levelPacks.length,
      itemExtent: _packExtent,
      itemBuilder: (context, i) => Column(
        children: [
          SizedBox(height: _packHeaderHeight, child: _packHeader(i)),
          SizedBox(
            height: gridHeight,
            child: GridView.builder(
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: rowExtent,
                mainAxisSpacing: _spacing,
                crossAxisSpacing: _spacing,
              ),
              itemCount: levelsPerPack,
              itemBuilder: (context, j) => _thumb(levelPacks[i].firstLevel + j),
            ),
          ),
        ],
      ),
    );
  }

  Widget _packHeader(int packIndex) {
    final pack = levelPacks[packIndex];
    final progress = widget.game.progress;
    final isOpen = progress.isUnlocked(pack.firstLevel);
    final status = isOpen
        ? '${progress.solvedInPack(pack)}/$levelsPerPack solved'
        : 'Finish pack ${pack.number - 1} to unlock';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Pack ${pack.number} · ${pack.sizeLabel}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: isOpen ? AppColors.text : AppColors.muted,
            ),
            maxLines: 1,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
      ],
    );
  }

  Widget _thumb(int index) {
    final progress = widget.game.progress;
    return LevelThumb(
      key: ValueKey('level-$index'),
      index: index,
      stars: progress.resultOf(index)?.stars,
      isCurrent: index == widget.game.level.index,
      onTap: progress.isUnlocked(index) ? () => widget.onSelected(index) : null,
    );
  }
}

class _Header extends StatelessWidget {
  const new({required this.stars, required this.available});

  final int stars;
  final int available;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            'Levels',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
        ),
        const Icon(Icons.star_rounded, size: 18, color: AppColors.star),
        const SizedBox(width: 4),
        Text(
          '$stars / $available',
          semanticsLabel: '$stars of $available stars',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.muted,
            fontFeatures: numberFeatures,
          ),
        ),
      ],
    ),
  );
}
