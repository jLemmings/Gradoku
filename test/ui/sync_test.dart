import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/ui/about_sheet.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

class _FakeLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  final opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

void main() {
  late FakeAccounts accounts;
  late FakeCloud cloud;
  setUp(() {
    accounts = FakeAccounts();
    cloud = FakeCloud();
  });

  Future<AppHarness> openSettings(
    WidgetTester tester, {
    Progress progress = const Progress(),
  }) async {
    final app = await AppHarness.start(
      tester,
      progress: progress,
      play: false,
      accounts: accounts,
      cloud: cloud,
    );
    await app.openMenu('Settings');
    return app;
  }

  Future<void> tap(AppHarness app, String text) async {
    final target = find.text(text);
    await app.tester.ensureVisible(target);
    await app.tester.pump();
    await app.tester.tap(target);
    await app.settle();
  }

  testWidgets('is hidden where it is not available', (tester) async {
    final app = await AppHarness.start(tester, play: false);
    await app.openMenu('Settings');
    expect(find.text('Sync between devices'), findsNothing);
  });

  testWidgets('is optional, and brings progress over when used', (
    tester,
  ) async {
    cloud.saved['ann'] = solvedUpTo(7);
    final app = await openSettings(tester);
    expect(cloud.syncs, 0);
    await tap(app, 'Sync between devices');
    expect(find.text('ann@example.com'), findsOneWidget);
    expect(find.text('Your progress is synced'), findsOneWidget);
    expect(app.progressStore.saved.results, hasLength(7));

    await tap(app, 'Sign out');
    expect(find.text('Sync between devices'), findsOneWidget);
    expect(app.progressStore.saved.results, hasLength(7));
  });

  testWidgets('explains failures', (tester) async {
    accounts.offline = true;
    final app = await openSettings(tester);
    await tap(app, 'Sync between devices');
    expect(find.textContaining("That didn't work"), findsOneWidget);

    accounts.offline = false;
    cloud.offline = true;
    await tap(app, 'Sync between devices');
    expect(find.textContaining("Couldn't sync"), findsOneWidget);
    cloud.offline = false;
    await tap(app, 'ann@example.com');
    expect(find.text('Your progress is synced'), findsOneWidget);
  });

  for (final (button, solved) in [('Add', 4), ('Replace', 1), ('Cancel', 4)]) {
    testWidgets("asks about someone else's progress: $button", (tester) async {
      cloud.saved['ann'] = solvedUpTo(1);
      final app = await openSettings(
        tester,
        progress: solvedUpTo(4).copyWith(owner: 'bob'),
      );
      await tap(app, 'Sync between devices');
      await tap(app, button);
      expect(app.progressStore.saved.results, hasLength(solved));
      expect(app.sync!.account == null, button == 'Cancel');
    });
  }

  testWidgets('the account can be deleted after confirming', (tester) async {
    accounts.current = ann;
    final app = await openSettings(tester, progress: solvedUpTo(2));
    expect(cloud.saved, isNotEmpty, reason: 'synced when the app opened');
    await tap(app, 'Delete account');
    await tap(app, 'Cancel');
    expect(cloud.saved, isNotEmpty);

    cloud.offline = true;
    await tap(app, 'Delete account');
    await tap(app, 'Delete');
    expect(find.textContaining("Couldn't delete"), findsOneWidget);

    cloud.offline = false;
    await tap(app, 'Delete account');
    await tap(app, 'Delete');
    expect(cloud.saved, isEmpty);
    expect(find.text('Sync between devices'), findsOneWidget);
    expect(app.progressStore.saved.results, hasLength(2));
  });

  testWidgets('a reset while signed in says it applies everywhere', (
    tester,
  ) async {
    accounts.current = ann;
    final app = await openSettings(tester, progress: solvedUpTo(2));
    await tap(app, 'Reset progress');
    expect(find.textContaining('on all your devices'), findsOneWidget);
    await tap(app, 'Reset');
    await tester.pump(const Duration(seconds: 3));
    await app.settle();
    expect(cloud.saved['ann']!.results, isEmpty);
    expect(cloud.saved['ann']!.resets, 1);
  });

  testWidgets('syncs when the app comes back', (tester) async {
    accounts.current = ann;
    final app = await openSettings(tester);
    cloud.saved['ann'] = solvedUpTo(3);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await app.settle();
    expect(app.progressStore.saved.results, hasLength(3));
  });

  testWidgets('about links to the privacy policy', (tester) async {
    final launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final app = await AppHarness.start(tester, play: false);
    await app.openMenu('About');
    await tester.tap(find.text('Privacy policy'));
    expect(launcher.opened, ['${AboutSheet.privacyPolicy}']);
  });
}
