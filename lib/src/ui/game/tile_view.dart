import 'package:gradoku/src/domain/color_math.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A single tile.
class TileView extends StatelessWidget {
  const new({
    required this.color,
    required this.radius,
    required this.row,
    required this.column,
    required this.isAnchor,
    required this.isRaised,
    required this.isMarkedCorrect,
    required this.onTap,
    this.number,
    this.animate = true,
    super.key,
  });

  final Color color;
  final double radius;
  final int row;
  final int column;
  final bool isAnchor;
  final bool isRaised;
  final bool isMarkedCorrect;
  final int? number;
  final bool animate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = OkLab.fromArgb(color.toARGB32()).lightness > 0.7;
    final ink = isLight ? const Color(0x8C000000) : const Color(0xE6FFFFFF);
    final label = [
      if (number != null) 'Tile $number',
      'row $row, column $column',
      if (isAnchor) 'fixed' else if (isMarkedCorrect) 'in the right place',
    ].join(', ');
    return Semantics(
      container: true,
      label: label,
      button: !isAnchor,
      selected: isRaised,
      onTap: isAnchor ? null : onTap,
      child: ExcludeSemantics(
        child: AnimatedScale(
          scale: isRaised ? 1.1 : 1,
          duration: animate ? const Duration(milliseconds: 140) : Duration.zero,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: isRaised
                  ? const [
                      BoxShadow(
                        color: Color(0x8C000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                      BoxShadow(color: Colors.white, spreadRadius: 4),
                      BoxShadow(color: AppColors.background, spreadRadius: 2),
                    ]
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _marks(constraints.maxWidth, ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _marks(double width, Color ink) => Stack(
    children: [
      if (number != null)
        Center(
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: ink,
              fontSize: width * 0.34,
              fontWeight: FontWeight.w600,
              fontFeatures: numberFeatures,
            ),
          ),
        ),
      if (isAnchor)
        Align(
          alignment: number == null ? Alignment.center : Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.all(number == null ? 0 : width * 0.1),
            child: _Dot(size: width * 0.11, color: ink),
          ),
        )
      else if (isMarkedCorrect)
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(width * 0.08),
            child: Icon(Icons.check_rounded, size: width * 0.24, color: ink),
          ),
        ),
    ],
  );
}

class _Dot extends StatelessWidget {
  const new({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}
