import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/level_catalog.dart';
import 'package:gradoku/src/ui/levels/level_list.dart';
import 'package:gradoku/src/ui/levels/level_thumb.dart';
import 'package:gradoku/src/ui/stars.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

Finder _level(int number) => find.byKey(ValueKey('level-${number - 1}'));

void main() {
  testWidgets('swiping up opens the level sheet', (tester) async {
    final app = await AppHarness.start(tester);
    expect(find.byType(LevelList), findsNothing);
    await tester.fling(find.text('Levels'), const Offset(0, -120), 800);
    await app.settle();
    expect(find.byType(LevelList), findsOneWidget);
  });

  testWidgets('shows stars, the current level and locks', (tester) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(2, stars: 2),
    );
    await app.openLevels();
    expect(find.text('4 / 3000'), findsOneWidget);
    expect(find.text('2 of 10 solved'), findsOneWidget);
    expect(find.text('Finish pack 1 to unlock'), findsOneWidget);

    LevelThumb thumb(int number) => tester.widget(_level(number));
    expect(thumb(2).stars, 2);
    expect(thumb(3).isCurrent, isTrue);
    expect(thumb(3).onTap, isNotNull);
    expect(thumb(4).onTap, isNull);
    expect(
      find.descendant(of: _level(1), matching: find.byType(Stars)),
      findsOneWidget,
    );
  });

  testWidgets('choosing a level opens it and closes the sheet', (tester) async {
    final app = await AppHarness.start(tester, progress: solvedUpTo(5));
    await app.openLevels();
    await tester.tap(_level(9));
    await app.settle();
    expect(find.byType(LevelList), findsOneWidget, reason: '9 is locked');

    await tester.tap(_level(2));
    await app.settle();
    expect(find.byType(LevelList), findsNothing);
    expect(app.game.level.number, 2);
    expect(app.progressStore.saved.currentLevel, 1);
  });

  testWidgets('opens scrolled to the current pack', (tester) async {
    final app = await AppHarness.start(tester, progress: solvedUpTo(75));
    await app.openLevels();
    expect(_level(76).hitTestable(), findsOneWidget);
    expect(_level(1), findsNothing);
  });

  testWidgets('can show the very last pack', (tester) async {
    final app = await AppHarness.start(
      tester,
      progress: solvedUpTo(levelCount - 1),
    );
    await app.openLevels();
    expect(_level(levelCount).hitTestable(), findsOneWidget);
  });

  testWidgets('is announced to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    final app = await AppHarness.start(tester, progress: solvedUpTo(1));
    await app.openLevels();
    expect(find.bySemanticsLabel('Level 1, 3 stars'), findsOneWidget);
    expect(find.bySemanticsLabel('Level 2'), findsWidgets);
    expect(find.bySemanticsLabel('Level 3, locked'), findsOneWidget);
    semantics.dispose();
  });

  group('on a wide window', () {
    testWidgets('levels are a side panel', (tester) async {
      final app = await AppHarness.start(
        tester,
        size: desktop,
        progress: solvedUpTo(3),
      );
      expect(find.byType(LevelList), findsOneWidget);
      await tester.tap(_level(1));
      await app.settle();
      expect(app.game.level.number, 1);
      expect(find.byType(LevelList), findsOneWidget);
    });

    testWidgets('L hides the panel and a button brings it back', (
      tester,
    ) async {
      final app = await AppHarness.start(tester, size: desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await app.settle();
      expect(find.byType(LevelList), findsNothing);
      await app.openLevels();
      expect(find.byType(LevelList), findsOneWidget);
    });
  });

  testWidgets('L opens the sheet on a narrow window, once', (tester) async {
    final app = await AppHarness.start(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await app.settle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await app.settle();
    expect(find.byType(LevelList), findsOneWidget);
  });
}
