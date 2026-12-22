import 'dart:math' as math;

import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/domain/board.dart';
import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/ui/game/board_geometry.dart';
import 'package:gradoku/src/ui/game/sweep_painter.dart';
import 'package:gradoku/src/ui/game/tile_view.dart';
import 'package:material_ui/material_ui.dart';

/// The grid of tiles. Reports taps and drags; it holds no game state itself.
class GameBoard extends StatefulWidget {
  const new({
    required this.level,
    required this.board,
    required this.onTap,
    required this.onSwap,
    this.selected,
    this.settings = const Settings(),
    super.key,
  });

  final Level level;
  final Board board;
  final int? selected;
  final Settings settings;
  final ValueChanged<int> onTap;
  final void Function(int from, int to) onSwap;

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  int? _dragged;
  Offset _dragOffset = Offset.zero;

  /// The tiles that aren't being dragged, and what they were built from.
  ///
  /// A drag rebuilds the board on every frame. Reusing these means only the
  /// dragged tile is rebuilt, which matters on boards of up to 252 tiles.
  List<Widget> _stillTiles = const [];
  Object? _stillTilesKey;

  bool get _reduceMotion =>
      widget.settings.reduceMotion || MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(GameBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final solved = widget.board.isSolved;
    if (solved && !oldWidget.board.isSolved && !_reduceMotion) {
      _sweep.forward(from: 0);
    } else if (!solved) {
      _sweep.reset();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  void _startDrag(DragStartDetails details, BoardGeometry geometry) {
    final position = geometry.positionAt(details.localPosition);
    if (widget.board.isSolved || widget.board.isAnchor(position)) return;
    setState(() {
      _dragged = position;
      _dragOffset = Offset.zero;
    });
  }

  void _updateDrag(DragUpdateDetails details) {
    if (_dragged == null) return;
    setState(() => _dragOffset += details.delta);
  }

  void _endDrag(BoardGeometry geometry) {
    final from = _dragged;
    if (from == null) return;
    final centre = geometry.rectOf(from).center + _dragOffset;
    setState(() => _dragged = null);
    if (!(Offset.zero & geometry.size).contains(centre)) return;
    final to = geometry.positionAt(centre);
    if (widget.board.canSwap(from, to)) widget.onSwap(from, to);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final geometry = BoardGeometry(
        rows: widget.board.rows,
        cols: widget.board.cols,
        size: constraints.biggest,
      );
      // Raised tiles go last so they are painted above their neighbours.
      final raised = _dragged ?? widget.selected;
      final key = (widget, constraints.biggest, raised, _reduceMotion);
      if (key != _stillTilesKey) {
        _stillTilesKey = key;
        _stillTiles = [
          for (var i = 0; i < widget.board.tiles.length; i++)
            if (i != raised) _tile(i, geometry),
        ];
      }
      return GestureDetector(
        // Each tile has its own semantics action.
        excludeFromSemantics: true,
        onTapUp: (details) =>
            widget.onTap(geometry.positionAt(details.localPosition)),
        onPanStart: (details) => _startDrag(details, geometry),
        onPanUpdate: _updateDrag,
        onPanEnd: (_) => _endDrag(geometry),
        onPanCancel: () => setState(() => _dragged = null),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(child: ColoredBox(color: Colors.transparent)),
            ..._stillTiles,
            if (raised != null) _tile(raised, geometry),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SweepPainter(progress: _sweep, geometry: geometry),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _tile(int position, BoardGeometry geometry) {
    final tile = widget.board.tiles[position];
    final isDragged = position == _dragged;
    final rect = geometry
        .rectOf(position)
        .shift(isDragged ? _dragOffset : Offset.zero);
    return AnimatedPositioned.fromRect(
      key: ValueKey((widget.level.index, tile)),
      duration: isDragged || _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      rect: rect,
      child: TileView(
        key: ValueKey('tile-$tile'),
        color: Color(widget.level.colors[tile]),
        radius: geometry.tileRadius,
        row: position ~/ geometry.cols + 1,
        column: position % geometry.cols + 1,
        isAnchor: widget.board.isAnchor(position),
        isRaised: isDragged || position == widget.selected,
        isMarkedCorrect:
            widget.settings.markCorrect &&
            !widget.board.isSolved &&
            widget.board.isCorrect(position),
        number: widget.settings.tileNumbers ? tile + 1 : null,
        animate: !_reduceMotion,
        onTap: () => widget.onTap(position),
      ),
    );
  }
}

/// The largest board of this shape that fits in [available].
Size fitBoard(Board board, Size available) {
  final cell = math.min(
    available.width / board.cols,
    available.height / board.rows,
  );
  return Size(cell * board.cols, cell * board.rows);
}
