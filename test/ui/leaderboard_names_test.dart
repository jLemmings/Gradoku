import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/ui/leaderboard/name_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fonts.dart';

/// Uses the real font, because the one in other tests is much wider.
void main() {
  setUpAll(loadFonts);

  // Turquoise and Tortoise are among the longest words.
  const name = PlayerName(color: 30, animal: 38);

  for (final scale in [1.0, 1.3, 1.5, 2.0]) {
    testWidgets('long names keep their words whole at ${scale}x text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final app = await AppHarness.start(
        tester,
        size: smallPhone,
        progress: solvedUpTo(1000),
        play: false,
        accounts: FakeAccounts(current: ann),
        leaderboard: FakeLeaderboard([
          entryOf('ann', 3000, color: name.color, animal: name.animal),
        ]),
      );

      void expectWhole(Finder text) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        final longestWord = paragraph.getMinIntrinsicWidth(double.infinity);
        expect(paragraph.size.width, greaterThanOrEqualTo(longestWord));
      }

      await tester.tap(find.byTooltip('Leaderboard'));
      await app.settlePage();
      await tester.ensureVisible(find.text('${name.label} (you)'));
      expectWhole(find.text('${name.label} (you)'));

      await tester.ensureVisible(find.text('Change name'));
      await tester.pump();
      await tester.tap(find.text('Change name'));
      await app.settlePage();
      expectWhole(
        find.descendant(
          of: find.byType(NameDialog),
          matching: find.text(name.label),
        ),
      );
    });
  }
}
