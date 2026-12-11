import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/accounts/accounts_api.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/feed/saved_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_accounts.dart';

void main() {
  late FakeAccountsServer server;
  late MemorySessionStore store;
  late SavedStore saved;
  late AuthState auth;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeAccountsServer();
    store = MemorySessionStore();
    saved = SavedStore();
    auth = AuthState(
      api: server.api,
      store: store,
      social: FakeSocial(appleOn: true),
      saved: saved,
    );
  });

  test('starts signed out and works without an account', () async {
    await auth.restore();
    expect(auth.signedIn, isFalse);
    await saved.toggle('p1'); // saving locally needs no account
    expect(saved.value, {'p1'});
    expect(server.calls, isEmpty); // nothing was sent anywhere
    await auth.toggleLike(
      'p1',
    ); // likes work signed out too (kept on the device)
    expect(auth.likes, {'p1'});
    expect(server.calls, isEmpty);
  });

  test(
    'providers: parsed from the server, empty when it cannot answer',
    () async {
      expect((await auth.loadProviders()).google, isTrue);
      server.providers = {
        'providers': ['email'],
      };
      final p = await auth.loadProviders();
      expect([p.email, p.google, p.apple], [true, false, false]);
      server.providers = {'email': false};
      expect((await auth.loadProviders()).any, isFalse);
    },
  );

  test(
    'For you signed out posts the local likes and seen ids to /recommend',
    () async {
      await auth.toggleLike('a');
      await auth.toggleLike('b');
      auth.markSeen('s1');
      await Future<void>.delayed(Duration.zero);
      await auth.forYou(cursor: 3);
      expect(server.calls, ['POST /recommend']);
      expect(server.recommendCalls.single['likes'], ['a', 'b']);
      expect(server.recommendCalls.single['seen'], ['s1']);
      expect(server.recommendCalls.single['cursor'], 3);
    },
  );

  test(
    'signing in uploads local likes once and merges without duplicates',
    () async {
      server.likes.add('server-only');
      server.likes.add('both');
      await auth.toggleLike('both');
      await auth.toggleLike('local-only');
      expect(server.calls, isEmpty);
      await auth.verifyEmailCode('me@example.com', '123456');
      expect(server.likes.toSet(), {'server-only', 'both', 'local-only'});
      expect(server.likes, hasLength(3)); // no duplicates
      expect(auth.likes, {'server-only', 'both', 'local-only'});
      expect(server.calls.where((c) => c == 'POST /me/likes/both'), isEmpty);
    },
  );

  test('email code sign-in stores the session', () async {
    await auth.sendEmailCode(' me@example.com ');
    await auth.verifyEmailCode('me@example.com', '123456');
    expect(auth.signedIn, isTrue);
    expect(auth.account!.label, 'Me Tester');
    expect((await store.read())!.token, 'pr_test');
  });

  test('a wrong code is an error and signs nobody in', () async {
    await expectLater(
      auth.verifyEmailCode('me@example.com', '000000'),
      throwsA(
        isA<AccountsException>().having((e) => e.code, 'code', 'bad_code'),
      ),
    );
    expect(auth.signedIn, isFalse);
  });

  test('Google and Apple sign-in; cancelling is not an error', () async {
    final social = FakeSocial(appleOn: true)..cancel = true;
    final a = AuthState(api: server.api, store: store, social: social);
    expect(await a.signInWithGoogle(), isFalse);
    expect(await a.signInWithApple(), isFalse);
    expect(a.signedIn, isFalse);
    social.cancel = false;
    expect(await a.signInWithGoogle(), isTrue);
    expect(a.signedIn, isTrue);
    final b = AuthState(
      api: server.api,
      store: MemorySessionStore(),
      social: social,
    );
    expect(await b.signInWithApple(), isTrue);
  });

  test('restore keeps a valid session and drops a dead one', () async {
    store.session = Session(
      'pr_test',
      const Account(id: 'a1', email: 'e', name: 'n'),
    );
    await auth.restore();
    expect(auth.signedIn, isTrue);

    server.sessionValid = false;
    final again = AuthState(
      api: server.api,
      store: store,
      social: FakeSocial(),
    );
    await again.restore();
    expect(again.signedIn, isFalse);
    expect(await store.read(), isNull);
  });

  test(
    'saved merges local and server on sign-in, then syncs changes',
    () async {
      server.saved.addAll(['s1', 's2']);
      await saved.toggle('local1');
      await auth.verifyEmailCode('me@example.com', '123456');
      expect(saved.value, {'s1', 's2', 'local1'});
      expect(server.saved, ['s1', 's2', 'local1']); // pushed back
      await saved.toggle('s1'); // later change goes up
      await Future<void>.delayed(Duration.zero);
      expect(server.saved, ['s2', 'local1']);
    },
  );

  test('like is optimistic; a server refusal keeps it on the device', () async {
    await auth.verifyEmailCode('me@example.com', '123456');
    final pending = auth.toggleLike('p1');
    expect(auth.isLiked('p1'), isTrue); // flipped before the answer
    await pending;
    expect(server.likes, ['p1']);
    await auth.toggleLike('p1');
    expect(auth.isLiked('p1'), isFalse);
    expect(server.likes, isEmpty);

    server.failLikes = true;
    await auth.toggleLike('p2');
    expect(
      auth.isLiked('p2'),
      isTrue,
    ); // offline-first: stays, uploaded at next sign-in
  });

  test('likes are loaded after sign-in', () async {
    server.likes.add('old');
    await auth.verifyEmailCode('me@example.com', '123456');
    expect(auth.isLiked('old'), isTrue);
  });

  test('sign out clears the session and local saves', () async {
    await auth.verifyEmailCode('me@example.com', '123456');
    await saved.toggle('p1');
    await auth.signOut();
    expect(auth.signedIn, isFalse);
    expect(await store.read(), isNull);
    expect(saved.value, isEmpty);
  });

  test('delete account calls DELETE /me and clears local data', () async {
    await auth.verifyEmailCode('me@example.com', '123456');
    await saved.toggle('p1');
    await auth.deleteAccount();
    expect(server.deleted, isTrue);
    expect(auth.signedIn, isFalse);
    expect(await store.read(), isNull);
    expect(saved.value, isEmpty);
    expect(auth.likes, isEmpty);
  });

  test('a failed delete keeps the account signed in', () async {
    await auth.verifyEmailCode('me@example.com', '123456');
    server.failDelete = true;
    await expectLater(auth.deleteAccount(), throwsA(isA<AccountsException>()));
    expect(auth.signedIn, isTrue);
    expect(server.deleted, isFalse);
  });
}
