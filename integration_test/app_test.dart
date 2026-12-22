import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/app.dart';
import 'package:gradoku/src/data/prefs_repositories.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:gradoku/src/state/settings_controller.dart';
import 'package:gradoku/src/ui/game/game_screen.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/solver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Own keys, so running this on a device never touches real progress.
  const progressKey = 'integration_test.progress';
  const settingsKey = 'integration_test.settings';
  final prefs = SharedPreferencesAsync();

  Future<void> clear() =>
      prefs.clear(allowList: const {progressKey, settingsKey});

  setUp(clear);
  tearDown(clear);

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      GradokuApp(
        key: UniqueKey(),
        progress: await ProgressController.load(
          PrefsProgressRepository(prefs, key: progressKey),
        ),
        settings: await SettingsController.load(
          PrefsSettingsRepository(prefs, key: settingsKey),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('solving level 1 unlocks level 2, which survives a restart', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('Level 1'), findsOneWidget);

    final game = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    expect(game.progress.isUnlocked(1), isFalse);
    for (final (from, to) in solutionFor(game.board)) {
      for (final position in [from, to]) {
        final tile = game.board.tiles[position];
        await tester.tap(find.byKey(ValueKey('tile-$tile')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }
    }
    expect(find.text('Solved'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Level 2'), findsOneWidget);

    await launch(tester);
    expect(find.text('Level 2'), findsOneWidget);
    final restored = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    expect(restored.progress.resultOf(0)!.stars, 3);
  });
}
