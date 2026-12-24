import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/game/game_board.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

/// Overflows fail these tests by themselves, as layout errors do.
void main() {
  const dev = BuildInfo(channel: 'dev', version: '1', branch: 'b', commit: 'c');

  for (final (name, size) in [
    ('small phone', smallPhone),
    ('phone', phone),
    ('landscape phone', landscapePhone),
    ('tablet', const Size(820, 1180)),
    ('desktop', desktop),
    ('small desktop window', const Size(920, 600)),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits a $name at ${scale}x text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        // One level for each grid shape.
        final shapes = {for (final pack in levelPacks) pack.sizeLabel: pack};
        for (final pack in shapes.values) {
          await AppHarness.start(
            tester,
            size: size,
            progress: solvedUpTo(pack.firstLevel),
            settings: const Settings(tileNumbers: true),
            buildInfo: dev,
          );
          final board = tester.getRect(find.byType(GameBoard));
          expect((Offset.zero & size).contains(board.topLeft), isTrue);
          expect((Offset.zero & size).contains(board.bottomRight), isTrue);
          expect(
            board.width / board.height,
            closeTo(pack.cols / pack.rows, 0.01),
          );
          expect(find.byTooltip('Undo').hitTestable(), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('fits the start screen on a $name at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        for (final solved in [0, 47, 999, 1000]) {
          await AppHarness.start(
            tester,
            size: size,
            progress: solvedUpTo(solved),
            buildInfo: dev,
            play: false,
          );
          // Scroll far enough for the floating play button to appear.
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -1200),
          );
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Play level').hitTestable(),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('fits the win and sheets on a $name at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final app = await AppHarness.start(tester, size: size);
        await app.solve();
        expect(find.text('Next').hitTestable(), findsOneWidget);
        await app.openMenu('Settings');
        await tester.tapAt(const Offset(5, 5));
        await app.settle();
        await app.openMenu('About');
        await tester.tapAt(const Offset(5, 5));
        await app.settle();
        if (size.width < 900) await app.openLevels();
      });

      testWidgets('fits the leaderboard on a $name at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final accounts = FakeAccounts();
        final app = await AppHarness.start(
          tester,
          size: size,
          progress: solvedUpTo(1000),
          buildInfo: dev,
          play: false,
          accounts: accounts,
          leaderboard: FakeLeaderboard([
            for (var i = 0; i < 60; i++)
              // Turquoise Hedgehog is among the longest names.
              entryOf('$i', 3000 - i, color: 30, animal: 12),
          ]),
        );
        Future<void> tap(String text) async {
          await tester.ensureVisible(find.text(text));
          await tester.pump();
          await tester.tap(find.text(text));
          await app.settlePage();
        }

        await tester.tap(find.byTooltip('Leaderboard'));
        await app.settlePage();
        await tap('Sign in with Google');
        await tap('Join the leaderboard');
        await tap('Another name');
        await tap('Join');
        expect(find.text('You are number 1'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await app.settle();
        expect(find.text('Turquoise Hedgehog'), findsWidgets);
      });

      testWidgets('fits the sync dialogs on a $name at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final app = await AppHarness.start(
          tester,
          size: size,
          progress: solvedUpTo(1).copyWith(owner: 'bob'),
          play: false,
          accounts: FakeAccounts(),
        );
        await app.openMenu('Settings');
        Future<void> tap(String text) async {
          await tester.scrollUntilVisible(
            find.text(text),
            80,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.ensureVisible(find.text(text));
          await tester.pump();
          await tester.tap(find.text(text));
          await app.settle();
        }

        await tap('Sync between devices');
        await tester.tap(find.text('Add').hitTestable());
        await app.settle();
        await tap('Delete account');
        expect(find.text('Delete').hitTestable(), findsOneWidget);
      });
    }
  }
}
