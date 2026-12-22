import 'package:gradoku/src/ui/stars.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Shown under a solved board. Counts down, then moves on to the next level.
class WinPanel extends StatefulWidget {
  const new({
    required this.moves,
    required this.perfectMoves,
    required this.stars,
    required this.nextLevelNumber,
    required this.onReplay,
    required this.onNext,
    this.paused = false,
    super.key,
  });

  final int moves;
  final int perfectMoves;
  final int stars;

  /// Null after the last level.
  final int? nextLevelNumber;
  final VoidCallback onReplay;
  final VoidCallback onNext;

  /// Holds the countdown, e.g. while a sheet covers the screen.
  final bool paused;

  static const countdown = Duration(seconds: 4);

  @override
  State<WinPanel> createState() => _WinPanelState();
}

class _WinPanelState extends State<WinPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown;

  @override
  void initState() {
    super.initState();
    _countdown =
        AnimationController(
          vsync: this,
          duration: WinPanel.countdown,
          // This is a timer. By default, turning animations off in
          // the system settings would make it finish almost at once.
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((status) {
          if (status.isCompleted) widget.onNext();
        });
    _syncCountdown();
  }

  @override
  void didUpdateWidget(WinPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCountdown();
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  void _syncCountdown() {
    if (widget.paused || widget.nextLevelNumber == null) {
      _countdown.stop();
    } else if (!_countdown.isAnimating && !_countdown.isCompleted) {
      _countdown.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(
      fontSize: 14,
      color: AppColors.muted,
      fontFeatures: numberFeatures,
    );
    final next = widget.nextLevelNumber;
    final isPerfect = widget.moves == widget.perfectMoves;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: const Text(
              'Solved',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
            ),
          ),
          Stars(earned: widget.stars, size: 36),
          const SizedBox(height: 4),
          Text(
            isPerfect
                ? '${widget.moves} moves · perfect'
                : '${widget.moves} moves · ${widget.perfectMoves} is perfect',
            style: muted,
          ),
          const SizedBox(height: 14),
          if (next == null)
            const Text('That was the last level.', style: muted)
          else ...[
            SizedBox(
              width: 220,
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _countdown,
                  builder: (context, _) => LinearProgressIndicator(
                    value: _countdown.value,
                    minHeight: 3,
                    color: AppColors.text,
                    backgroundColor: AppColors.raised,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Level $next is next', style: muted),
          ],
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                onPressed: widget.onReplay,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Replay'),
              ),
              if (next != null) ...[
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: widget.onNext,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text('Next'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
