import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// App name, level number and menu.
class TopBar extends StatelessWidget {
  const new({
    required this.levelNumber,
    required this.isDevBuild,
    required this.onRestart,
    required this.onSettings,
    required this.onAbout,
    required this.onMenuToggled,
    super.key,
  });

  final int levelNumber;
  final bool isDevBuild;
  final VoidCallback onRestart;
  final VoidCallback onSettings;
  final VoidCallback onAbout;

  /// Called with true when the menu opens and false when it closes.
  final ValueChanged<bool> onMenuToggled;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        const SizedBox(width: 20),
        const _BrandMark(),
        const SizedBox(width: 10),
        // Both sides shrink to fit when the system text size is large.
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const Text(
                  'Gradoku',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                ),
                if (isDevBuild) ...[
                  const SizedBox(width: 8),
                  const _DevBadge(),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              'Level $levelNumber',
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.muted,
                fontFeatures: numberFeatures,
              ),
            ),
          ),
        ),
        PopupMenuButton<VoidCallback>(
          tooltip: 'Menu',
          icon: const Icon(Icons.more_vert_rounded),
          onOpened: () => onMenuToggled(true),
          onCanceled: () => onMenuToggled(false),
          onSelected: (action) {
            onMenuToggled(false);
            action();
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: onRestart, child: const Text('Restart level')),
            PopupMenuItem(value: onSettings, child: const Text('Settings')),
            PopupMenuItem(value: onAbout, child: const Text('About')),
          ],
        ),
        const SizedBox(width: 4),
      ],
    ),
  );
}

class _BrandMark extends StatelessWidget {
  const new();

  static const _colors = [
    Color(0xFFF6D27A),
    Color(0xFFF0917C),
    Color(0xFF3DB3A4),
    Color(0xFF4746B0),
  ];

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox.square(
      dimension: 20,
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        children: [
          for (final color in _colors)
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    ),
  );
}

class _DevBadge extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.star,
      borderRadius: BorderRadius.circular(4),
    ),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      child: Text(
        'DEV',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.background,
        ),
      ),
    ),
  );
}
