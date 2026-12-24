import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/app.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/state/game_controller.dart';
import 'package:gradoku/src/state/leaderboard_controller.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/state/sync_controller.dart';
import 'package:gradoku/src/ui/game/game_screen.dart';
import 'package:gradoku/src/ui/home/play_button.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'solver.dart';

const phone = Size(390, 844);
const smallPhone = Size(320, 568);
const landscapePhone = Size(844, 390);
const desktop = Size(1440, 900);

/// The running app plus the fakes behind it.
class AppHarness {
  new _(this.tester, this.progressStore, this.settingsStore, this.sync);

  final WidgetTester tester;
  final FakeProgressRepository progressStore;
  final FakeSettingsRepository settingsStore;

  /// Null unless the app was started with accounts.
  final SyncController? sync;

  /// Starts the app and presses Play, unless [play] is false. Without
  /// [accounts], syncing and the leaderboard aren't available.
  static Future<AppHarness> start(
    WidgetTester tester, {
    Size size = phone,
    Progress progress = const Progress(),
    Settings settings = const Settings(),
    BuildInfo buildInfo = BuildInfo.current,
    bool play = true,
    FakeAccounts? accounts,
    FakeCloud? cloud,
    FakeLeaderboard? leaderboard,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final progressStore = FakeProgressRepository(progress);
    final controller = await ProgressController.load(progressStore);
    final sync = accounts == null
        ? null
        : SyncController(
            accounts: accounts,
            cloud: cloud ?? FakeCloud(),
            progress: controller,
          );
    final board = sync == null
        ? null
        : LeaderboardController(
            repository: leaderboard ?? FakeLeaderboard(),
            sync: sync,
            progress: controller,
          );
    if (sync != null) addTearDown(sync.dispose);
    if (board != null) addTearDown(board.dispose);
    final harness = AppHarness._(
      tester,
      progressStore,
      FakeSettingsRepository(settings),
      sync,
    );
    await tester.pumpWidget(
      GradokuApp(
        progress: controller,
        sync: sync,
        leaderboard: board,
        settings: await SettingsController.load(harness.settingsStore),
        buildInfo: buildInfo,
      ),
    );
    await tester.pump();
    if (play) await harness.play();
    return harness;
  }

  GameController get game =>
      tester.widget<GameScreen>(find.byType(GameScreen)).game;

  /// The tile currently at [position].
  Finder tileAt(int position) =>
      find.byKey(ValueKey('tile-${game.board.tiles[position]}'));

  /// Lets short animations finish without running out the win countdown.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Lets one screen replace another, which takes longer.
  Future<void> settlePage() async {
    await settle();
    await settle();
  }

  /// Opens the next unsolved level from the start screen.
  Future<void> play() async {
    final button = find.byType(PlayButton).first;
    // With very large text it can start below the edge of a small screen.
    if (button.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(button);
      await tester.pump();
    }
    await tester.tap(button);
    await settlePage();
  }

  Future<void> goBack() async {
    await tester.tap(find.byTooltip('All levels'));
    await settlePage();
  }

  Future<void> tapTile(int position) async {
    await tester.tap(tileAt(position));
    await settle();
  }

  /// Solves the level by tapping, exactly as a player would.
  Future<void> solve() async {
    for (final (from, to) in solutionFor(game.board)) {
      for (final position in [from, to]) {
        await tester.tap(tileAt(position));
        // The first frame starts the animations and the second ends them.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }
    }
  }

  Future<void> openMenu(String item) async {
    await tester.tap(find.byTooltip('Menu'));
    await settle();
    await tester.tap(find.text(item));
    await settle();
  }

  Future<void> openLevels() async {
    await tester.tap(find.text('Levels'));
    await settle();
  }
}
