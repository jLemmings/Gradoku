import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:gradoku/src/build_info.dart';
import 'package:gradoku/src/data/account_repository.dart';
import 'package:gradoku/src/data/firebase/connect_sync.dart';
import 'package:gradoku/src/data/firebase/firebase_account_repository.dart';
import 'package:gradoku/src/data/firebase/firebase_config.dart';
import 'package:gradoku/src/data/firebase/firestore_leaderboard_repository.dart';
import 'package:gradoku/src/data/firebase/firestore_progress_repository.dart';
import 'package:gradoku/src/data/player_name.dart';
import 'package:gradoku/src/data/progress.dart';
import 'package:gradoku/src/state/progress_controller.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import '../helpers/fakes.dart';

/// Google's side of signing in.
class _FakeGoogle extends GoogleSignInPlatform {
  GoogleSignInExceptionCode? fails;
  InitParameters? parameters;
  int signOuts = 0;

  @override
  Future<void> init(InitParameters params) async => parameters = params;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    if (fails case final code?) throw GoogleSignInException(code: code);
    return const AuthenticationResults(
      user: GoogleSignInUserData(email: 'ann@example.com', id: 'google-ann'),
      authenticationTokens: AuthenticationTokenData(idToken: 'token'),
    );
  }

  @override
  Future<void> signOut(SignOutParams params) async => signOuts++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('progress in Firestore', () {
    late FakeFirebaseFirestore firestore;
    late FirestoreProgressRepository cloud;
    var verified = 0;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      cloud = FirestoreProgressRepository(firestore);
      verified = 0;
    });

    Future<Progress> sync(Progress local) =>
        cloud.sync('ann', local, beforeCreating: () async => verified++);

    DocumentReference<Map<String, dynamic>> document() =>
        firestore.collection('players').doc('ann');

    test('is created once, in the shape the rules expect', () async {
      final merged = await sync(solvedUpTo(2));
      expect(merged.results, hasLength(2));
      expect(verified, 1);
      final saved = (await document().get()).data()!;
      expect(saved.keys, unorderedEquals(['results', 'resets', 'updatedAt']));
      expect(saved['resets'], 0);
      expect(saved['results'], {
        '0': {'stars': 3, 'moves': 20},
        '1': {'stars': 3, 'moves': 20},
      });

      await sync(solvedUpTo(3));
      expect(verified, 1);
    });

    test('combines two devices', () async {
      await sync(solvedUpTo(5, moves: 30));
      final merged = await sync(solvedUpTo(2));
      expect(merged.results, hasLength(5));
      expect(merged.results[0]!.moves, 20);
      expect(merged.results[4]!.moves, 30);
    });

    test('is left alone when nothing is new', () async {
      await sync(solvedUpTo(2));
      final before = (await document().get()).data()!['updatedAt'];
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await sync(solvedUpTo(1));
      expect((await document().get()).data()!['updatedAt'], before);
    });

    test('takes in progress that had no account yet, despite resets', () async {
      await sync(const Progress(resets: 2, owner: 'ann'));
      final merged = await sync(solvedUpTo(3));
      expect(merged.results, hasLength(3));
      expect(merged.resets, 2);
    });

    test("drops this account's results from before a reset", () async {
      await sync(const Progress(resets: 2, owner: 'ann'));
      final merged = await sync(solvedUpTo(3).copyWith(owner: 'ann'));
      expect(merged.results, isEmpty);
    });

    test('is never overwritten if it cannot be read', () async {
      for (final damaged in <Map<String, dynamic>>[
        {'results': 'x', 'resets': 0},
        {
          'results': {
            'one': {'stars': 1, 'moves': 1},
          },
          'resets': 0,
        },
      ]) {
        await document().set(damaged);
        await expectLater(sync(solvedUpTo(1)), throwsA(isA<SyncException>()));
        expect((await document().get()).data(), damaged);
      }
    });

    test('is deleted along with the leaderboard entry', () async {
      await sync(solvedUpTo(1));
      final entry = firestore.collection('leaderboard').doc('ann');
      await entry.set({'stars': 3});
      await cloud.delete('ann');
      expect((await document().get()).exists, isFalse);
      expect((await entry.get()).exists, isFalse);
    });

    test('reports failures from Firebase', () async {
      whenCalling(Invocation.method(#delete, null))
          .on(document())
          .thenThrow(FirebaseException(plugin: 'x', code: 'unavailable'));
      await expectLater(
        cloud.delete('ann'),
        throwsA(
          isA<SyncException>().having(
            (e) => '$e',
            'text',
            contains('unavailable'),
          ),
        ),
      );
    });
  });

  group('leaderboard in Firestore', () {
    late FakeFirebaseFirestore firestore;
    late FirestoreLeaderboardRepository leaderboard;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      leaderboard = FirestoreLeaderboardRepository(firestore);
    });

    DocumentReference<Map<String, dynamic>> document(String id) =>
        firestore.collection('leaderboard').doc(id);

    test('entries have the shape the rules expect', () async {
      await leaderboard.save(entryOf('ann', 5, color: 1, animal: 2));
      expect((await document('ann').get()).data(), {
        'color': 1,
        'animal': 2,
        'stars': 5,
        'solved': 2,
      });
    });

    test('lists the best players and counts those above', () async {
      for (final (id, stars) in [('ann', 5), ('bob', 9), ('cat', 7)]) {
        await leaderboard.save(entryOf(id, stars));
      }
      final top = await leaderboard.top(2);
      expect(top.map((player) => player.id), ['bob', 'cat']);
      expect(top.first.score, (stars: 9, solved: 3));
      expect(await leaderboard.countAbove(5, limit: 9), 2);
      expect(await leaderboard.countAbove(0, limit: 2), 2);
      expect(await leaderboard.countAbove(9, limit: 9), 0);
    });

    test('updates only the score, and only of those who joined', () async {
      const score = (stars: 8, solved: 4);
      expect(await leaderboard.update('ann', score), isNull);
      expect((await document('ann').get()).exists, isFalse);

      await leaderboard.save(entryOf('ann', 5, color: 1, animal: 2));
      expect((await leaderboard.update('ann', null))!.score.stars, 5);
      final updated = await leaderboard.update('ann', score);
      expect(updated!.score, score);
      expect(updated.name, const PlayerName(color: 1, animal: 2));
      expect((await document('ann').get()).data(), {
        'color': 1,
        'animal': 2,
        'stars': 8,
        'solved': 4,
      });
    });

    test('players can be removed', () async {
      await leaderboard.save(entryOf('ann', 5));
      await leaderboard.remove('ann');
      expect((await document('ann').get()).exists, isFalse);
    });

    test('reports failures and unreadable entries', () async {
      await document('ann').set({'stars': 'many'});
      await expectLater(leaderboard.top(5), throwsA(isA<SyncException>()));
      whenCalling(Invocation.method(#get, null))
          .on(document('bob'))
          .thenThrow(FirebaseException(plugin: 'x', code: 'unavailable'));
      await expectLater(
        leaderboard.update('bob', null),
        throwsA(isA<SyncException>()),
      );
    });
  });

  group('accounts', () {
    late _FakeGoogle google;
    late MockUser user;
    late MockFirebaseAuth auth;
    late FirebaseAccountRepository accounts;

    void start({bool signedIn = false}) {
      google = _FakeGoogle();
      GoogleSignInPlatform.instance = google;
      user = MockUser(uid: 'ann', email: 'ann@example.com');
      auth = MockFirebaseAuth(mockUser: user, signedIn: signedIn);
      accounts = FirebaseAccountRepository(
        auth: auth,
        google: GoogleSignIn.instance,
        googleClientId: 'web-client',
      );
    }

    test('sign in with Google', () async {
      start();
      expect(accounts.current, isNull);
      final account = await accounts.signIn();
      expect(account!.id, 'ann');
      expect(account.email, 'ann@example.com');
      expect(accounts.current!.id, 'ann');
      expect(google.parameters!.serverClientId, 'web-client');
    });

    test('closing the dialog is not an error', () async {
      start();
      google.fails = GoogleSignInExceptionCode.canceled;
      expect(await accounts.signIn(), isNull);
      expect(accounts.current, isNull);
    });

    test('failures are reported', () async {
      start();
      google.fails = GoogleSignInExceptionCode.clientConfigurationError;
      await expectLater(accounts.signIn(), throwsA(isA<SyncException>()));
      google.fails = null;
      whenCalling(Invocation.method(#signInWithCredential, null))
          .on(auth)
          .thenThrow(FirebaseAuthException(code: 'network-request-failed'));
      await expectLater(accounts.signIn(), throwsA(isA<SyncException>()));
    });

    test('signing out also forgets the Google account', () async {
      start(signedIn: true);
      final signedOut = expectLater(accounts.signedOut, emits(anything));
      await accounts.signOut();
      await signedOut;
      expect(accounts.current, isNull);
      expect(google.signOuts, 1);
    });

    test('identity is confirmed before deleting', () async {
      start(signedIn: true);
      expect(await accounts.confirmIdentity(), isTrue);
      await accounts.verify();
      await accounts.delete();
      expect(google.signOuts, 1);

      google.fails = GoogleSignInExceptionCode.canceled;
      expect(await accounts.confirmIdentity(), isFalse);
    });
  });

  group('connecting', () {
    const config = FirebaseConfig(
      options: FirebaseOptions(
        apiKey: 'key',
        appId: 'app',
        messagingSenderId: 'sender',
        projectId: 'project',
      ),
      googleClientId: 'client',
    );
    final progress = ProgressController(FakeProgressRepository());
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('is skipped without a project or on other platforms', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      expect(await connectSync(progress, null), isNull);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(await connectSync(progress, config), isNull);
    });

    test('released and test builds use different projects', () {
      BuildInfo build(String channel) =>
          BuildInfo(channel: channel, version: '', branch: '', commit: '');
      expect(firebaseConfigFor(build('release')), same(releaseFirebase));
      expect(firebaseConfigFor(build('dev')), same(devFirebase));
      expect(firebaseConfigFor(build('')), same(devFirebase));
    });
  });
}
