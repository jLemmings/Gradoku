import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/game/win_panel.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/solver.dart';

void main() {
  // Level 1 is 4 × 4 with a fixed frame, so 5, 6, 9 and 10 can move.
  const a = 5;
  const b = 6;
  const anchor = 1;

  testWidgets('play opens the next level', (tester) async {
    await AppHarness.start(tester, progress: solvedUpTo(11));
    expect(find.text('Level 12'), findsOneWidget);
    expect(find.text('Pack 2 · 5 × 5'), findsOneWidget);
  });

  testWidgets('tapping two tiles swaps them', (tester) async {
    final app = await AppHarness.start(tester);
    final before = app.game.board.tiles;
    final from = tester.getCenter(app.tileAt(a));
    final to = tester.getCenter(app.tileAt(b));

    await app.tapTile(a);
    expect(app.game.selected, a);
    await app.tapTile(b);

    expect(app.game.board.tiles[b], before[a]);
    expect(find.text('1  move', findRichText: true), findsOneWidget);
    // The tiles really are in each other's place on screen.
    final moved = tester.getCenter(find.byKey(ValueKey('tile-${before[a]}')));
    expect((moved - to).distance, lessThan(1));
    expect((moved - from).distance, greaterThan(20));
  });

  testWidgets('dragging a tile onto another swaps them', (tester) async {
    final app = await AppHarness.start(tester);
    final before = app.game.board.tiles;
    final offset =
        tester.getCenter(app.tileAt(10)) - tester.getCenter(app.tileAt(a));
    await tester.drag(app.tileAt(a), offset);
    await app.settle();
    expect(app.game.board.tiles[10], before[a]);
    expect(app.game.moves, 1);
  });

  testWidgets('a dragged tile follows the pointer', (tester) async {
    final app = await AppHarness.start(tester);
    final tile = app.tileAt(a);
    final start = tester.getCenter(tile);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    expect((tester.getCenter(tile) - start).dy, greaterThan(15));
    await gesture.cancel();
    await app.settle();
    expect((tester.getCenter(tile) - start).distance, lessThan(1));
    expect(app.game.moves, 0);
  });

  testWidgets('drags that lead nowhere change nothing', (tester) async {
    final app = await AppHarness.start(tester);
    final before = app.game.board.tiles;
    final toAnchor =
        tester.getCenter(app.tileAt(anchor)) - tester.getCenter(app.tileAt(a));

    await tester.drag(app.tileAt(a), toAnchor);
    await app.settle();
    await tester.drag(app.tileAt(anchor), -toAnchor);
    await app.settle();
    await tester.drag(app.tileAt(a), const Offset(0, -400));
    await app.settle();

    expect(app.game.board.tiles, before);
    expect(app.game.moves, 0);
  });

  testWidgets('undo works from the button and the keyboard', (tester) async {
    final app = await AppHarness.start(tester);
    final before = app.game.board.tiles;
    app.game.swap(a, b);
    await app.settle();
    await tester.tap(find.byTooltip('Undo'));
    await app.settle();
    expect(app.game.board.tiles, before);

    app.game.swap(a, b);
    await app.settle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(app.game.board.tiles, before);
  });

  testWidgets('the menu restarts the level', (tester) async {
    final app = await AppHarness.start(tester);
    app.game.swap(a, b);
    await app.openMenu('Restart level');
    expect(app.game.moves, 0);
    expect(app.game.board, app.game.level.start);
  });

  group('winning', () {
    testWidgets('shows the result, then loads the next level', (tester) async {
      final app = await AppHarness.start(tester);
      await app.solve();
      final moves = app.game.moves;
      expect(find.text('Solved'), findsOneWidget);
      expect(find.text('$moves moves · perfect'), findsOneWidget);
      expect(app.progressStore.saved.results[0]!.stars, 3);

      await tester.pump(WinPanel.countdown);
      await app.settle();
      expect(find.text('Level 2'), findsOneWidget);
      expect(find.text('Solved'), findsNothing);
    });

    testWidgets('does not move the board', (tester) async {
      final app = await AppHarness.start(tester);
      final before = tester.getRect(app.tileAt(0));
      await app.solve();
      await app.settle();
      expect(tester.getRect(app.tileAt(0)), before);
    });

    testWidgets('can be skipped ahead or replayed', (tester) async {
      final app = await AppHarness.start(tester);
      await app.solve();
      await tester.tap(find.text('Replay'));
      await app.settle();
      expect(app.game.level.number, 1);
      expect(app.game.moves, 0);
      expect(find.textContaining('best', findRichText: true), findsOneWidget);

      await app.solve();
      await tester.tap(find.text('Next'));
      await app.settle();
      expect(app.game.level.number, 2);
    });

    testWidgets('says how many moves were needed', (tester) async {
      final app = await AppHarness.start(tester);
      app.game
        ..swap(a, b)
        ..swap(a, b);
      await tester.pump();
      await app.solve();
      final perfect = app.game.level.perfectMoves;
      expect(
        find.text('${perfect + 2} moves · $perfect is perfect'),
        findsOneWidget,
      );
    });

    testWidgets('waits while a sheet or menu is open', (tester) async {
      final app = await AppHarness.start(tester);
      await app.solve();
      await app.openLevels();
      await tester.pump(WinPanel.countdown * 2);
      expect(app.game.level.number, 1);

      await tester.tapAt(const Offset(200, 20));
      await app.settle();
      await tester.tap(find.byTooltip('Menu'));
      await app.settle();
      await tester.pump(WinPanel.countdown * 2);
      expect(app.game.level.number, 1);

      await tester.tapAt(const Offset(20, 800));
      await app.settle();
      await tester.pump(WinPanel.countdown);
      await app.settle();
      expect(app.game.level.number, 2);
    });

    testWidgets('the last level has no next one', (tester) async {
      final app = await AppHarness.start(
        tester,
        progress: solvedUpTo(levelCount - 1),
      );
      // Tapping through 240 swaps would take a while.
      for (final (from, to) in solutionFor(app.game.board)) {
        app.game.swap(from, to);
      }
      await app.settle();
      expect(find.text('That was the last level.'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
      await tester.pump(WinPanel.countdown * 2);
      expect(app.game.level.number, levelCount);
    });

    testWidgets('gives time to read when animations are off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final app = await AppHarness.start(tester);
      await app.solve();
      await tester.pump(WinPanel.countdown ~/ 2);
      expect(app.game.level.number, 1);
      await tester.pump(WinPanel.countdown);
      expect(app.game.level.number, 2);
    });
  });

  group('settings change the board:', () {
    Finder checks() => find.byIcon(Icons.check_rounded);

    testWidgets('correct tiles are marked unless turned off', (tester) async {
      final app = await AppHarness.start(tester, progress: solvedUpTo(1));
      final free = [
        for (var i = 0; i < app.game.board.tiles.length; i++)
          if (!app.game.board.isAnchor(i) && app.game.board.isCorrect(i)) i,
      ];
      expect(checks(), findsNWidgets(free.length));
      // Put one more tile home, so there is certainly something to mark.
      final home = app.game.board.tiles.indexWhere(
        (tile) => !app.game.board.isCorrect(tile),
      );
      await app.tapTile(home);
      await app.tapTile(app.game.board.tiles[home]);
      expect(tester.widgetList(checks()).length, greaterThan(free.length));

      await app.openMenu('Settings');
      await tester.tap(find.text('Mark correct tiles'));
      await app.settle();
      expect(app.settingsStore.saved.markCorrect, isFalse);
      expect(checks(), findsNothing);
    });

    testWidgets('tile numbers show where each tile belongs', (tester) async {
      final app = await AppHarness.start(
        tester,
        settings: const Settings(tileNumbers: true),
      );
      for (var i = 0; i < 16; i++) {
        final number = app.game.board.tiles[i] + 1;
        expect(
          find.descendant(of: app.tileAt(i), matching: find.text('$number')),
          findsOneWidget,
        );
      }
    });

    testWidgets('reduced motion swaps instantly', (tester) async {
      final app = await AppHarness.start(
        tester,
        settings: const Settings(reduceMotion: true),
      );
      final tile = app.game.board.tiles[a];
      final target = tester.getCenter(app.tileAt(b));
      app.game.swap(a, b);
      await tester.pump();
      await tester.pump();
      final now = tester.getCenter(find.byKey(ValueKey('tile-$tile')));
      expect((now - target).distance, lessThan(1));
    });
  });

  group('haptics', () {
    Future<List<Object?>> feedbackWhilePlaying(
      WidgetTester tester,
      Settings settings,
    ) async {
      final calls = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            calls.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final app = await AppHarness.start(tester, settings: settings);
      await app.tapTile(anchor);
      await app.solve();
      return calls;
    }

    testWidgets('mark selecting, swapping and winning', (tester) async {
      final calls = await feedbackWhilePlaying(tester, const Settings());
      expect(calls.first, 'HapticFeedbackType.selectionClick');
      expect(calls, contains('HapticFeedbackType.lightImpact'));
      expect(calls.last, 'HapticFeedbackType.heavyImpact');
    });

    testWidgets('can be turned off', (tester) async {
      final calls = await feedbackWhilePlaying(
        tester,
        const Settings(haptics: false),
      );
      expect(calls, isEmpty);
    });
  });

  testWidgets('can be played with a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    final app = await AppHarness.start(tester);
    final node = tester.getSemantics(app.tileAt(a));
    expect(node.label, 'row 2, column 2');
    expect(
      tester.getSemantics(app.tileAt(anchor)).label,
      'row 1, column 2, fixed',
    );
    tester.semantics.tap(find.semantics.byLabel('row 2, column 2'));
    await tester.pump();
    expect(app.game.selected, a);
    semantics.dispose();
  });
}
