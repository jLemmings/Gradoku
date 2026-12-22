@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/domain/level.dart';
import 'package:gradoku/src/ui/levels/board_preview.dart';
import 'package:gradoku/src/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/app_harness.dart';
import '../test/helpers/fakes.dart';
import '../test/helpers/fonts.dart';

/// Draws the images for the Google Play listing. See docs/store/README.md.
void main() {
  setUpAll(loadFonts);

  Future<void> save(WidgetTester tester, String name) async {
    // Tests normally draw shadows as solid outlines.
    debugDisableShadows = false;
    for (final view in tester.binding.renderViews) {
      view.visitChildren(_repaint);
    }
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/store/$name.png'),
    );
    debugDisableShadows = true;
  }

  Future<AppHarness> start(
    WidgetTester tester, {
    int solved = 0,
    bool play = true,
  }) async {
    final app = await AppHarness.start(
      tester,
      size: const Size(432, 768),
      progress: solvedUpTo(solved),
      play: play,
    );
    // 1080 × 1920 once saved.
    tester.view
      ..physicalSize = const Size(1080, 1920)
      ..devicePixelRatio = 2.5;
    await app.settle();
    return app;
  }

  testWidgets('1: start screen', (tester) async {
    await start(tester, play: false);
    await save(tester, 'phone-1-start');
  });

  testWidgets('2: playing', (tester) async {
    final app = await start(tester, solved: 11);
    await app.tapTile(7);
    await save(tester, 'phone-2-play');
  });

  testWidgets('3: solved', (tester) async {
    final app = await start(tester, solved: 22);
    await app.solve();
    await tester.pump(const Duration(milliseconds: 1300));
    await save(tester, 'phone-3-solved');
  });

  testWidgets('4: levels', (tester) async {
    await start(tester, solved: 47, play: false);
    await save(tester, 'phone-4-levels');
  });

  testWidgets('5: a large level', (tester) async {
    await start(tester, solved: 400);
    await save(tester, 'phone-5-large');
  });

  testWidgets('feature graphic', (tester) async {
    tester.view
      ..physicalSize = const Size(1024, 500)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final level = Level.at(11);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 72),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gradoku',
                        style: TextStyle(
                          fontSize: 92,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Put the colours\nback in order',
                        style: TextStyle(
                          fontSize: 36,
                          height: 1.25,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox.square(
                  dimension: 380,
                  child: BoardPreview(spec: level.spec, colors: level.colors),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await save(tester, 'feature-graphic');
  });
}

void _repaint(RenderObject object) {
  object
    ..markNeedsPaint()
    ..visitChildren(_repaint);
}
