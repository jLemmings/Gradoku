@Tags(['golden'])
@TestOn('linux')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

void main() {
  setUpAll(_loadFonts);

  Future<void> matches(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('images/$name.png'),
  );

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
    await AppHarness.start(tester, progress: solvedUpTo(119));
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

/// Tests draw text as boxes by default. Use the fonts from the Flutter SDK.
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String file) async =>
      ByteData.sublistView(await File('$fonts/$file').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await Future.wait([roboto.load(), icons.load()]);
}
