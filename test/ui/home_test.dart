import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/game/game_screen.dart';
import 'package:gradoku/src/ui/home/home_intro.dart';
import 'package:gradoku/src/ui/home/home_screen.dart';
import 'package:gradoku/src/ui/levels/level_thumb.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

Finder _level(int number) => find.byKey(ValueKey('level-${number - 1}'));

void main() {
  testWidgets('the app opens on an explanation and not in a level', (
    tester,
  ) async {
    final app = await AppHarness.start(tester, play: false);
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(WelcomeIntro), findsOneWidget);
    expect(find.text('Put the colours\nback in order'), findsOneWidget);
    expect(find.text('1000 levels'), findsOneWidget);
    expect(tester.widget<LevelThumb>(_level(1)).isCurrent, isTrue);
    expect(tester.widget<LevelThumb>(_level(2)).onTap, isNull);

    await app.play();
    expect(app.game.level.number, 1);
  });

  testWidgets('shows progress and the next level when coming back', (
    tester,
  ) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(4, stars: 2),
      play: false,
    );
    expect(find.byType(WelcomeIntro), findsNothing);
    expect(find.text('Level 5'), findsOneWidget);
    expect(find.text('4 of 1000 solved'), findsOneWidget);
    expect(find.text('8 / 3000'), findsOneWidget);
    await app.play();
    expect(app.game.level.number, 5);
  });

  testWidgets('going back shows what was just solved', (tester) async {
    final app = await AppHarness.start(tester);
    await app.solve();
    await app.goBack();
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('1 of 1000 solved'), findsOneWidget);
    expect(tester.widget<LevelThumb>(_level(1)).stars, 3);
    expect(tester.widget<LevelThumb>(_level(2)).isCurrent, isTrue);
  });

  testWidgets('the system back gesture returns to the start screen', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    await tester.binding.handlePopRoute();
    await app.settlePage();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('an unfinished level is still there when returning', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    app.game.swap(5, 6);
    await app.goBack();
    await app.play();
    expect(app.game.moves, 1);
  });

  testWidgets(
    'solved levels can be replayed and locked ones cannot be opened',
    (tester) async {
      final app = await AppHarness.start(
        tester,
        progress: solvedUpTo(5),
        play: false,
      );
      await tester.tap(_level(7));
      await app.settle();
      expect(find.byType(GameScreen), findsNothing);

      await tester.tap(_level(2));
      await app.settle();
      expect(app.game.level.number, 2);

      // Play still leads to the next unsolved level.
      await app.goBack();
      await app.play();
      expect(app.game.level.number, 6);
    },
  );

  testWidgets('can jump to the next level and play it from there', (
    tester,
  ) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(640),
      play: false,
    );
    expect(_level(641), findsNothing);
    expect(find.text('Play level 641'), findsNothing);
    await tester.tap(find.text('Go to level 641'));
    await app.settle();
    expect(_level(641).hitTestable(), findsOneWidget);
    expect(_level(642).hitTestable(), findsOneWidget);

    await tester.tap(find.text('Play level 641'));
    await app.settlePage();
    expect(app.game.level.number, 641);
  });

  testWidgets('the last level is not hidden behind the play button', (
    tester,
  ) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(levelCount - 1),
      play: false,
    );
    await tester.tap(find.text('Go to level $levelCount'));
    await app.settle();
    expect(_level(levelCount).hitTestable(), findsOneWidget);
    await tester.tap(_level(levelCount));
    await app.settlePage();
    expect(app.game.level.number, levelCount);
  });

  testWidgets('says so when every level is solved', (tester) async {
    await AppHarness.start(
      tester,
      progress: solvedUpTo(levelCount),
      play: false,
    );
    expect(find.text('All 1000 levels solved'), findsOneWidget);
  });

  testWidgets('settings and about open from the menu', (tester) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(3),
      play: false,
    );
    await app.openMenu('About');
    expect(find.textContaining('Swap the tiles'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await app.settle();

    await app.openMenu('Settings');
    await tester.tap(find.text('Reset progress'));
    await app.settle();
    await tester.tap(find.text('Reset'));
    await app.settle();
    expect(app.progressStore.saved.results, isEmpty);
    expect(find.byType(WelcomeIntro), findsOneWidget);
  });
}
