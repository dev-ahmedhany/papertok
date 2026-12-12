import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/accounts/sha256.dart';
import 'package:papertok/accounts/social_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_accounts.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('sha256Hex', () {
    test('matches the published test vectors', () {
      expect(
        sha256Hex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('handles a multi-block input and non-ASCII text', () {
      expect(
        sha256Hex('a' * 1000),
        '41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3',
      );
      expect(sha256Hex('é'), hasLength(64));
    });
  });

  group('nonce and state', () {
    test('random tokens are URL-safe, long enough and different each time', () {
      final a = randomToken(32), b = randomToken(32);
      expect(a, isNot(b));
      expect(a.length, greaterThanOrEqualTo(43));
      expect(a, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
    });

    test('the web state starts with "web" and is random', () {
      final a = newAppleState(Random(1)), b = newAppleState(Random(2));
      expect(a, startsWith('web'));
      expect(a, isNot(b));
    });

    test('a returned state must equal the saved one', () {
      checkAppleState('webabc', 'webabc'); // fine
      expect(
        () => checkAppleState('webabc', 'webxyz'),
        throwsA(isA<AppleStateMismatch>()),
      );
      expect(
        () => checkAppleState('webabc', null),
        throwsA(isA<AppleStateMismatch>()),
      );
      expect(
        () => checkAppleState(null, 'webabc'),
        throwsA(isA<AppleStateMismatch>()),
      );
      expect(
        () => checkAppleState('', ''),
        returnsNormally,
      ); // empty is equal (never produced)
    });
  });

  group('server calls', () {
    late FakeAccountsServer server;
    late AuthState auth;
    setUp(() {
      server = FakeAccountsServer();
      auth = AuthState(
        api: server.api,
        store: MemorySessionStore(),
        social: FakeSocial(appleOn: true),
      );
    });

    test(
      'Sign in with Apple sends the raw nonce and the authorization code',
      () async {
        expect(await auth.signInWithApple(), isTrue);
        final body = server.appleBodies.single;
        expect(body['identity_token'], 'apple-identity-token');
        expect(body['nonce'], 'raw-nonce-123');
        expect(body['authorization_code'], 'apple-auth-code');
        expect(body['name'], 'Me Tester');
      },
    );

    test('optional fields are left out when Apple did not give them', () async {
      final api = server.api;
      await api.apple('tok');
      expect(server.appleBodies.last.keys, ['identity_token']);
    });

    test('sign-out calls /auth/logout with the Bearer token, then clears the device', () async {
      await auth.signInWithApple();
      final token = auth.token!;
      await auth.signOut();
      expect(server.calls, contains('POST /auth/logout'));
      expect(server.logoutAuth.single, 'Bearer $token');
      expect(auth.signedIn, isFalse);
    });

    test('sign-out still works when the logout call fails (offline)', () async {
      await auth.signInWithApple();
      server.sessionValid = false; // the fake now answers 401 to Bearer calls
      server.failAuthRoutes = true;
      await auth.signOut();
      expect(auth.signedIn, isFalse);
    });

    test('signed out: sign-out makes no call at all', () async {
      await auth.signOut();
      expect(server.calls, isNot(contains('POST /auth/logout')));
    });
  });
}
