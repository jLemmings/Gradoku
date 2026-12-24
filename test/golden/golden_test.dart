@Tags(['golden'])
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fonts.dart';

void main() {
  setUpAll(loadFonts);

  Future<void> matches(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('images/$name.png'),
  );

  testWidgets('start screen, first time', (tester) async {
    await AppHarness.start(tester, play: false);
    await matches('home_first_time');
  });

  testWidgets('start screen, coming back', (tester) async {
    await AppHarness.start(tester, progress: solvedUpTo(47), play: false);
    await matches('home');
    await tester.tap(find.text('Go to level 48'));
    await tester.pumpAndSettle();
    await matches('home_scrolled');
  });

  testWidgets('start screen among the largest levels', (tester) async {
    await AppHarness.start(tester, progress: solvedUpTo(994), play: false);
    await tester.tap(find.text('Go to level 995'));
    await tester.pumpAndSettle();
    await matches('home_largest_levels');
  });

  testWidgets('start screen on a desktop', (tester) async {
    await AppHarness.start(tester, size: desktop, play: false);
    await matches('home_desktop');
  });

  testWidgets('playing', (tester) async {
    final app = await AppHarness.start(tester, progress: solvedUpTo(11));
    await app.tapTile(7);
    await matches('playing');
  });

  testWidgets('playing with tile numbers on a dev build', (tester) async {
    await AppHarness.start(
      tester,
      progress: solvedUpTo(11),
      settings: const Settings(tileNumbers: true),
      buildInfo: const BuildInfo(
        channel: 'dev',
        version: '1',
        branch: 'b',
        commit: 'c',
      ),
    );
    await matches('tile_numbers');
  });

  testWidgets('largest level', (tester) async {
    await AppHarness.start(tester, progress: solvedUpTo(999));
    await matches('largest_level');
  });

  testWidgets('winning', (tester) async {
    final app = await AppHarness.start(tester, progress: solvedUpTo(11));
    await app.solve();
    await tester.pump(const Duration(milliseconds: 300));
    await matches('winning_sweep');
    await tester.pump(const Duration(seconds: 1));
    await matches('solved');
  });

  testWidgets('level sheet', (tester) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(11, stars: 2),
    );
    await app.openLevels();
    await matches('level_sheet');
  });

  testWidgets('settings', (tester) async {
    final app = await AppHarness.start(tester);
    await app.openMenu('Settings');
    await matches('settings');
  });

  testWidgets('leaderboard', (tester) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(47),
      play: false,
      accounts: FakeAccounts(current: ann),
      leaderboard: FakeLeaderboard([
        for (final (i, stars) in [
          2710, 1984, 1984, 1203, 640, 388, 97, 60, 12, //
        ].indexed)
          entryOf('$i', stars, color: i * 7 % 32, animal: i * 11 % 40),
        entryOf('ann', 0, color: 29, animal: 26),
      ]),
    );
    await matches('home_with_leaderboard');
    await tester.tap(find.byTooltip('Leaderboard'));
    await app.settlePage();
    await matches('leaderboard');
  });

  testWidgets('landscape phone', (tester) async {
    await AppHarness.start(
      tester,
      size: landscapePhone,
      progress: solvedUpTo(11),
    );
    await matches('landscape');
  });

  testWidgets('desktop', (tester) async {
    await AppHarness.start(tester, size: desktop, progress: solvedUpTo(36));
    await matches('desktop');
  });
}
