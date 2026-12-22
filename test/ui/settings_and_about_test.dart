import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/ui/settings/settings_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

void main() {
  const dev = BuildInfo(
    channel: 'dev',
    version: '0.1.0-dev.7',
    branch: 'feature/sweep',
    commit: 'abc1234',
  );
  const release = BuildInfo(
    channel: 'release',
    version: '1.2.0',
    branch: 'main',
    commit: 'def5678',
  );

  testWidgets('every setting can be switched and is saved', (tester) async {
    final app = await AppHarness.start(tester);
    final before = app.settingsStore.saved.toJson();
    await app.openMenu('Settings');
    for (final title in [
      'Mark correct tiles',
      'Tile numbers',
      'Haptics',
      'Reduce motion',
    ]) {
      await tester.tap(find.text(title));
      await app.settle();
    }
    final after = app.settingsStore.saved.toJson();
    for (final key in before.keys) {
      expect(after[key], isNot(before[key]), reason: key);
    }
  });

  testWidgets('resetting progress asks first', (tester) async {
    final app = await AppHarness.start(tester, progress: solvedUpTo(5));
    await app.openMenu('Settings');
    await tester.tap(find.text('Reset progress'));
    await app.settle();
    await tester.tap(find.text('Cancel'));
    await app.settle();
    expect(app.progressStore.saved.results, hasLength(5));

    await tester.tap(find.text('Reset progress'));
    await app.settle();
    await tester.tap(find.text('Reset'));
    await app.settle();
    expect(app.progressStore.saved.results, isEmpty);
    expect(app.game.level.number, 1);
    expect(find.byType(SettingsSheet), findsNothing);
  });

  testWidgets('a dev build is badged and says where it came from', (
    tester,
  ) async {
    final app = await AppHarness.start(tester, buildInfo: dev);
    expect(find.text('DEV'), findsOneWidget);
    await app.openMenu('About');
    expect(find.text('0.1.0-dev.7'), findsOneWidget);
    expect(find.text('feature/sweep'), findsOneWidget);
    expect(find.text('abc1234'), findsOneWidget);
  });

  testWidgets('a release build shows only its version', (tester) async {
    final app = await AppHarness.start(tester, buildInfo: release);
    expect(find.text('DEV'), findsNothing);
    await app.openMenu('About');
    expect(find.text('1.2.0'), findsOneWidget);
    expect(find.text('Branch'), findsNothing);
  });

  testWidgets('about links to the open-source licences', (tester) async {
    final app = await AppHarness.start(tester);
    await app.openMenu('About');
    await tester.tap(find.text('Open-source licences'));
    await app.settle();
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
