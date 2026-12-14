import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:papertok/accounts/accounts_api.dart';
import 'package:papertok/accounts/social_sign_in.dart';

/// An in-memory stand-in for the accounts service.
class FakeAccountsServer {
  final saved = <String>[];
  final likes = <String>[];
  final interests = <String>[];
  final devices = <Map<String, dynamic>>[];
  final calls = <String>[];

  /// Every request's full URL (query included).
  final uris = <Uri>[];
  bool deleted = false;
  bool failLikes = false;
  bool failDelete = false;
  bool sessionValid = true;
  bool failAuthRoutes = false;
  String? lastCode;
  Map<String, dynamic> providers = {
    'email': true,
    'google': true,
    'apple': true,
  };
  final recommendCalls = <Map<String, dynamic>>[];
  final appleBodies = <Map<String, dynamic>>[];
  final logoutAuth = <String?>[];

  static const token = 'pr_test';
  static const accountJson = {
    'id': 'a1',
    'email': 'me@example.com',
    'name': 'Me Tester',
  };

  Map<String, dynamic> get session => {
    'token': token,
    'expires_at': 9999999999,
    'account': accountJson,
  };

  late final MockClient client = MockClient((req) async {
    final path = req.url.path.replaceFirst('/v1', '');
    calls.add('${req.method} $path');
    uris.add(req.url);
    http.Response ok(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
    http.Response fail(int status, String error) =>
        http.Response(jsonEncode({'error': error}), status);

    final body = req.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(req.body) as Map<String, dynamic>;
    if (path.startsWith('/auth/')) {
      switch (path) {
        case '/auth/providers':
          return ok(providers);
        case '/auth/email/start':
          lastCode = '123456';
          return ok({'ok': true});
        case '/auth/email/verify':
          return body['code'] == '123456' ? ok(session) : fail(400, 'bad_code');
        case '/auth/apple':
          appleBodies.add(body);
          return ok(session);
        case '/auth/logout':
          if (failAuthRoutes) return fail(500, 'boom');
          logoutAuth.add(req.headers['authorization']);
          return ok({'ok': true});
        case '/auth/google':
          return ok(session);
      }
      return fail(404, 'not_found');
    }
    if (path == '/recommend') {
      recommendCalls.add(body);
      return ok({'items': [], 'next_cursor': null});
    }
    if (req.headers['authorization'] != 'Bearer $token' || !sessionValid) {
      return fail(401, 'bad_session');
    }
    if (path == '/me' && req.method == 'GET') {
      return ok({'account': accountJson});
    }
    if (path == '/me' && req.method == 'DELETE') {
      if (failDelete) return fail(502, 'upstream');
      deleted = true;
      return ok({'ok': true});
    }
    if (path == '/me/saved') {
      if (req.method == 'PUT') {
        saved
          ..clear()
          ..addAll((body['paper_ids'] as List).cast<String>());
        return ok({'ok': true});
      }
      return ok({'paper_ids': saved});
    }
    if (path == '/me/devices' && req.method == 'POST') {
      devices.add(body);
      return ok({'ok': true});
    }
    if (path == '/me/interests') {
      if (req.method == 'PUT') {
        interests
          ..clear()
          ..addAll((body['interests'] as List).cast<String>());
        return ok({'ok': true});
      }
      return ok({'interests': interests});
    }
    if (path == '/me/likes' && req.method == 'GET') {
      return ok({'paper_ids': likes});
    }
    if (path.startsWith('/me/likes/')) {
      if (failLikes) return fail(502, 'upstream');
      final id = Uri.decodeComponent(path.substring('/me/likes/'.length));
      req.method == 'POST' ? likes.add(id) : likes.remove(id);
      return ok({'ok': true});
    }
    return fail(404, 'not_found');
  });

  AccountsApi get api => AccountsApi(client: client, base: 'http://test/v1');
}

class FakeSocial implements SocialSignIn {
  FakeSocial({this.googleOn = true, this.appleOn = false});
  final bool googleOn, appleOn;
  bool cancel = false;
  @override
  bool get googleAvailable => googleOn;
  @override
  bool get appleAvailable => appleOn;
  @override
  Widget? googleWebButton(void Function(String) onIdToken) => null;
  @override
  Future<String?> googleIdToken() async => cancel ? null : 'google-id-token';
  @override
  Future<AppleCredential?> apple() async => cancel
      ? null
      : const AppleCredential(
          'apple-identity-token',
          'Me Tester',
          nonce: 'raw-nonce-123',
          authorizationCode: 'apple-auth-code',
        );
}
