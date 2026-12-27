import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

void main() {
  late FakeAccounts accounts;
  late FakeLeaderboard leaderboard;
  setUp(() {
    accounts = FakeAccounts(current: ann);
    leaderboard = FakeLeaderboard([entryOf('bob', 30, animal: 1)]);
  });

  Future<AppHarness> open(WidgetTester tester, {Progress? progress}) async {
    final app = await AppHarness.start(
      tester,
      progress: progress ?? solvedUpTo(2),
      play: false,
      accounts: accounts,
      leaderboard: leaderboard,
    );
    await tester.tap(find.byTooltip('Leaderboard'));
    await app.settlePage();
    return app;
  }

  Future<void> tap(AppHarness app, String text) async {
    await app.tester.tap(find.text(text));
    await app.settlePage();
  }

  testWidgets('is hidden where it is not available', (tester) async {
    await AppHarness.start(tester, play: false);
    expect(find.byTooltip('Leaderboard'), findsNothing);
  });

  testWidgets('needs an account', (tester) async {
    accounts
      ..current = null
      ..offline = true;
    final app = await open(tester);
    expect(find.text('Amber Bear'), findsNothing);
    await tap(app, 'Sign in with Google');
    expect(find.textContaining("That didn't work"), findsOneWidget);

    accounts.offline = false;
    await tap(app, 'Sign in with Google');
    expect(find.text('Amber Bear'), findsOneWidget);
    expect(find.text('Join the leaderboard'), findsOneWidget);
  });

  testWidgets('asks about progress of another account', (tester) async {
    accounts.current = null;
    final app = await open(
      tester,
      progress: solvedUpTo(2).copyWith(owner: 'bob'),
    );
    await tap(app, 'Sign in with Google');
    await tap(app, 'Add');
    expect(find.text('Join the leaderboard'), findsOneWidget);
  });

  testWidgets('players can join, rename themselves and leave', (tester) async {
    final app = await open(tester);
    await tap(app, 'Join the leaderboard');
    await tap(app, 'Cancel');
    expect(leaderboard.saved.keys, ['bob']);

    await tap(app, 'Join the leaderboard');
    expect(find.textContaining("can't see your email"), findsOneWidget);
    await tap(app, 'Join');
    expect(find.text('You are number 2'), findsOneWidget);
    final name = leaderboard.saved['ann']!.name;
    expect(find.text('${name.label} (you)'), findsOneWidget);
    expect(find.text('2 levels'), findsOneWidget);

    await tap(app, 'Change name');
    await tap(app, 'Another name');
    await tap(app, 'Save');
    expect(leaderboard.saved['ann']!.name, isNot(name));

    await tap(app, 'Leave');
    expect(leaderboard.saved.keys, ['bob']);
    expect(find.text('Join the leaderboard'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await app.settlePage();
    expect(find.byTooltip('Leaderboard'), findsOneWidget);
  });

  testWidgets('does not make up a rank far down', (tester) async {
    leaderboard = FakeLeaderboard([
      for (var i = 0; i < 1200; i++) entryOf('$i', 100 + i),
      entryOf('ann', 1),
    ]);
    await open(tester);
    expect(find.text('You are below number 1000'), findsOneWidget);
  });

  testWidgets('explains failures and tries again', (tester) async {
    leaderboard.offline = true;
    final app = await open(tester);
    expect(find.textContaining("That didn't work"), findsOneWidget);
    leaderboard.offline = false;
    await tap(app, 'Try again');
    expect(find.textContaining("That didn't work"), findsNothing);
    expect(find.text('Amber Bear'), findsOneWidget);
  });

  testWidgets('pulling down loads it again', (tester) async {
    leaderboard.saved.clear();
    await open(tester);
    expect(find.textContaining('Nobody is on'), findsOneWidget);
    leaderboard.saved['cat'] = entryOf('cat', 1, animal: 2);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Amber Beaver'), findsOneWidget);
    expect(find.text('1 level'), findsOneWidget);
  });
}
