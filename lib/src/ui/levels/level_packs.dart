import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/ui/levels/level_thumb.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Sizes of the level packs in a list of a given width.
///
/// Every pack is equally high, so a list can jump straight to any of them.
class PackLayout {
  const new(this.width);

  final double width;

  static const headerHeight = 40.0;
  static const spacing = 10.0;
  static const _packGap = 20.0;

  /// Five or ten across, so a pack of ten always fills its rows.
  int get columns => width >= 560 ? levelsPerPack : levelsPerPack ~/ 2;

  double get thumbExtent =>
      (width - spacing * (columns - 1)) / columns + LevelThumb.captionHeight;

  double get gridHeight {
    final rows = levelsPerPack ~/ columns;
    return rows * thumbExtent + (rows - 1) * spacing;
  }

  double get packExtent => headerHeight + gridHeight + _packGap;

  /// Where the pack with [levelIndex] starts, measured from the first pack.
  double offsetOf(int levelIndex) =>
      (packOf(levelIndex).number - 1) * packExtent;
}

/// A sliver with every level, grouped by pack.
class LevelPacks extends StatelessWidget {
  const new({
    required this.progress,
    required this.layout,
    required this.highlighted,
    required this.onSelected,
    super.key,
  });

  final ProgressController progress;
  final PackLayout layout;

  /// The level to outline.
  final int highlighted;
  final ValueChanged<int> onSelected;

  @override
  // Packs have a fixed height, which limits how far their text can grow.
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.4,
    child: SliverFixedExtentList.builder(
      itemCount: levelPacks.length,
      itemExtent: layout.packExtent,
      itemBuilder: (context, i) => Column(
        children: [
          SizedBox(
            height: PackLayout.headerHeight,
            child: _header(levelPacks[i]),
          ),
          SizedBox(
            height: layout.gridHeight,
            child: GridView.builder(
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: layout.columns,
                mainAxisExtent: layout.thumbExtent,
                mainAxisSpacing: PackLayout.spacing,
                crossAxisSpacing: PackLayout.spacing,
              ),
              itemCount: levelsPerPack,
              itemBuilder: (context, j) => _thumb(levelPacks[i].firstLevel + j),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _header(LevelPack pack) {
    final isOpen = progress.isUnlocked(pack.firstLevel);
    final status = isOpen
        ? '${progress.solvedInPack(pack)} of $levelsPerPack solved'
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

  Widget _thumb(int index) => LevelThumb(
    key: ValueKey('level-$index'),
    index: index,
    stars: progress.resultOf(index)?.stars,
    isCurrent: index == highlighted,
    onTap: progress.isUnlocked(index) ? () => onSelected(index) : null,
  );
}
