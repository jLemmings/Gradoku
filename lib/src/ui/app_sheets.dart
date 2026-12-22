import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/about_sheet.dart';
import 'package:gradoku/src/ui/settings/settings_sheet.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showAppSheet(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: builder,
    );

Future<void> showSettingsSheet(
  BuildContext context, {
  required SettingsController settings,
  required GameController game,
  required SyncController? sync,
}) => showAppSheet(
  context,
  (context) => SettingsSheet(
    settings: settings,
    sync: sync,
    onResetProgress: () {
      game.progress.reset(everywhere: sync?.account != null);
      game.loadLevel(0);
    },
  ),
);

Future<void> showAboutSheet(BuildContext context, BuildInfo info) =>
    showAppSheet(context, (context) => AboutSheet(info: info));
