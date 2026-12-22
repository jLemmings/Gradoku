import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/home/play_button.dart';
import 'package:gradoku/src/ui/levels/board_preview.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Explains the game to someone who hasn't solved a level yet, by showing a
/// mixed-up board next to the same board in order.
class WelcomeIntro extends StatelessWidget {
  const new({required this.isWide, required this.onPlay, super.key});

  final bool isWide;
  final VoidCallback onPlay;

  /// Colourful, and small enough to take in at a glance.
  static final _example = Level.at(11);

  @override
  Widget build(BuildContext context) {
    final boards = Row(
      children: [
        Expanded(child: _board(tiles: _example.start.tiles)),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
        ),
        Expanded(child: _board()),
      ],
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Put the colours\nback in order',
          style: TextStyle(
            fontSize: 32,
            height: 1.15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Swap tiles until every colour blends into the next.',
          style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.muted),
        ),
        const SizedBox(height: 28),
        PlayButton(label: 'Play level 1', onPressed: onPlay),
      ],
    );
    if (isWide) {
      return Row(
        children: [
          Expanded(child: boards),
          const SizedBox(width: 40),
          Expanded(child: words),
        ],
      );
    }
    return Column(children: [boards, const SizedBox(height: 28), words]);
  }

  Widget _board({List<int>? tiles}) => AspectRatio(
    aspectRatio: _example.spec.cols / _example.spec.rows,
    child: BoardPreview(
      spec: _example.spec,
      colors: _example.colors,
      tiles: tiles,
    ),
  );
}

/// The next level to solve, with a button to play it.
class NextLevelCard extends StatelessWidget {
  const new({
    required this.level,
    required this.solved,
    required this.isWide,
    required this.onPlay,
    super.key,
  });

  final Level level;

  /// How many levels are solved so far.
  final int solved;
  final bool isWide;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(fontSize: 15, color: AppColors.muted);
    final spec = level.spec;
    final pack = packOf(level.index);
    final details = Row(
      children: [
        SizedBox(
          width: 96,
          child: AspectRatio(
            aspectRatio: spec.cols / spec.rows,
            child: BoardPreview(
              spec: spec,
              colors: level.colors,
              tiles: level.start.tiles,
              minGap: 1,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Level ${level.number}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text('Pack ${pack.number} · ${pack.sizeLabel}', style: muted),
              const SizedBox(height: 8),
              Text(
                solved == levelCount
                    ? 'All $levelCount levels solved'
                    : '$solved of $levelCount solved',
                style: muted,
              ),
            ],
          ),
        ),
      ],
    );
    final play = PlayButton(label: 'Play', onPressed: onPlay);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: isWide
            ? Row(
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 24),
                  SizedBox(width: 220, child: play),
                ],
              )
            : Column(children: [details, const SizedBox(height: 16), play]),
      ),
    );
  }
}
