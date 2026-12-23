import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// How to play, and which build this is.
class AboutSheet extends StatelessWidget {
  const new({required this.info, super.key});

  final BuildInfo info;

  static final Uri privacyPolicy = Uri.parse(
    'https://github.com/jLemmings/Gradoku/blob/master/PRIVACY.md',
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gradoku',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        const Text(
          'Swap the tiles until the colours blend smoothly from edge to edge. '
          'Tap two tiles, or drag one onto another. '
          'Tiles with a dot are already in place and stay there.',
          style: TextStyle(fontSize: 15, height: 1.45),
        ),
        const SizedBox(height: 20),
        _fact('Version', info.version),
        if (info.isDev) ...[
          _fact('Branch', info.branch),
          _fact('Commit', info.commit),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: () =>
              launchUrl(privacyPolicy, mode: LaunchMode.externalApplication),
          child: const Text('Privacy policy'),
        ),
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Gradoku',
            applicationVersion: info.version,
          ),
          child: const Text('Open-source licences'),
        ),
      ],
    ),
  );

  Widget _fact(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Expanded(child: SelectableText(value)),
      ],
    ),
  );
}
