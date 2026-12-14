import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api/models.dart';
import '../scenes/scene_level.dart';
import 'accounts_config.dart';

class Account {
  const Account({required this.id, required this.email, required this.name});
  final String id;
  final String email;
  final String name;

  factory Account.fromJson(Map<String, dynamic> j) => Account(
    id: '${j['id'] ?? ''}',
    email: '${j['email'] ?? ''}',
    name: '${j['name'] ?? ''}',
  );
  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name};

  /// What the UI shows: the name, or the email if there is no name.
  String get label => name.isNotEmpty ? name : email;
}

class Session {
  const Session(this.token, this.account);
  final String token;
  final Account account;
}

/// Which sign-in methods the server has configured (`GET /auth/providers`).
/// Anything the server does not mention counts as "not available".
class Providers {
  const Providers({
    this.email = false,
    this.google = false,
    this.apple = false,
  });
  static const none = Providers();
  final bool email, google, apple;
  bool get any => email || google || apple;

  /// Accepts `{"email":true,...}`, `{"providers":{...}}` or `{"providers":["email",...]}`.
  factory Providers.fromJson(Map<String, dynamic> j) {
    final p = j['providers'] ?? j;
    bool has(String k) =>
        p is Map ? p[k] == true : p is List && p.map((e) => '$e').contains(k);
    return Providers(
      email: has('email'),
      google: has('google'),
      apple: has('apple'),
    );
  }
}

/// An error answer from the accounts service: `{"error": "<code>"}`.
class AccountsException implements Exception {
  AccountsException(this.code, [this.status = 0]);
  final String code;
  final int status;
  bool get unauthorized => status == 401;
  @override
  String toString() => 'AccountsException($code, $status)';
}

/// Client for the accounts service (`/v1/auth/*` and `/v1/me/*`). Every call that needs a
/// session sends `Authorization: Bearer <token>`.
class AccountsApi {
  AccountsApi({http.Client? client, this.base = accountsBase, this.lang = 'en'})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String base;

  /// The UI language, sent as `lang=` with every call (For you answers in it).
  String lang;

  Future<Map<String, dynamic>> _call(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String>? query,
  }) async {
    // Every GET carries sv=<scene level>: it is part of the URL, so a browser can never replay an
    // old cached answer from before the URL changed (an old cache once hid a ready interest).
    // Every call carries the UI language.
    final q = {
      ...?query,
      if (method == 'GET') 'sv': '$kSceneLevel',
      'lang': lang,
    };
    final uri = Uri.parse('$base$path').replace(queryParameters: q);
    final headers = {
      'content-type': 'application/json',
      'authorization': ?(token == null ? null : 'Bearer $token'),
    };
    final encoded = body == null ? null : jsonEncode(body);
    final http.Response res;
    try {
      res = await (switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'PUT' => _client.put(uri, headers: headers, body: encoded),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => _client.post(uri, headers: headers, body: encoded),
      }).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw AccountsException('network_error');
    }
    Map<String, dynamic> json = {};
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      if (d is Map<String, dynamic>) json = d;
    } catch (_) {}
    if (res.statusCode >= 400) {
      throw AccountsException(
        '${json['error'] ?? 'http_error'}',
        res.statusCode,
      );
    }
    return json;
  }

  Session _session(Map<String, dynamic> j) => Session(
    '${j['token']}',
    Account.fromJson((j['account'] as Map).cast<String, dynamic>()),
  );

  Future<Providers> providers() async =>
      Providers.fromJson(await _call('GET', '/auth/providers'));

  /// "For you" without an account: the server ranks from the likes and seen ids kept on the device.
  /// The server reads the likes as `liked` (`likes` was never read: the likes did not count).
  Future<FeedPage> recommend(
    List<String> likes,
    List<String> seen, {
    int cursor = 0,
    int limit = 10,
  }) async => FeedPage.fromJson(
    await _call(
      'POST',
      '/recommend',
      body: {
        'liked': likes,
        'seen': seen,
        'cursor': cursor,
        'limit': limit,
        'sv': kSceneLevel,
        'lang': lang,
      },
    ),
  );

  Future<void> emailStart(String email) =>
      _call('POST', '/auth/email/start', body: {'email': email});

  Future<Session> emailVerify(String email, String code) async => _session(
    await _call(
      'POST',
      '/auth/email/verify',
      body: {'email': email, 'code': code},
    ),
  );

  Future<Session> google(String idToken) async => _session(
    await _call('POST', '/auth/google', body: {'id_token': idToken}),
  );

  Future<Session> apple(
    String identityToken, {
    String? name,
    String? nonce,
    String? authorizationCode,
  }) async => _session(
    await _call(
      'POST',
      '/auth/apple',
      body: {
        'identity_token': identityToken,
        'name': ?name,
        'nonce': ?nonce,
        'authorization_code': ?authorizationCode,
      },
    ),
  );

  /// Ends this session on the server (the token stops working at once).
  Future<void> logout(String token) =>
      _call('POST', '/auth/logout', token: token);

  Future<Account> me(String token) async {
    final j = await _call('GET', '/me', token: token);
    return Account.fromJson(
      ((j['account'] ?? j) as Map).cast<String, dynamic>(),
    );
  }

  Future<void> deleteMe(String token) => _call('DELETE', '/me', token: token);

  Future<List<String>> getSaved(String token) async =>
      _ids(await _call('GET', '/me/saved', token: token));

  Future<void> putSaved(String token, List<String> ids) =>
      _call('PUT', '/me/saved', token: token, body: {'paper_ids': ids});

  Future<void> addDevice(
    String token, {
    required String fcmToken,
    required String platform,
    required String tz,
  }) => _call(
    'POST',
    '/me/devices',
    token: token,
    body: {'fcm_token': fcmToken, 'platform': platform, 'tz': tz},
  );

  Future<void> removeDevice(String token, String fcmToken) => _call(
    'DELETE',
    '/me/devices/${Uri.encodeComponent(fcmToken)}',
    token: token,
  );

  Future<List<String>> getInterests(String token) async {
    final j = await _call('GET', '/me/interests', token: token);
    final l = j['interests'] ?? j['slugs'] ?? j['items'];
    return [
      if (l is List)
        for (final e in l) '$e',
    ];
  }

  Future<void> putInterests(String token, List<String> slugs) =>
      _call('PUT', '/me/interests', token: token, body: {'interests': slugs});

  Future<List<String>> getLikes(String token) async =>
      _ids(await _call('GET', '/me/likes', token: token));

  Future<void> like(String token, String paperId) =>
      _call('POST', '/me/likes/${Uri.encodeComponent(paperId)}', token: token);

  Future<void> unlike(String token, String paperId) => _call(
    'DELETE',
    '/me/likes/${Uri.encodeComponent(paperId)}',
    token: token,
  );

  Future<FeedPage> forYou(
    String token, {
    int cursor = 0,
    int limit = 10,
  }) async => FeedPage.fromJson(
    await _call(
      'GET',
      '/me/for-you',
      token: token,
      query: {'cursor': '$cursor', 'limit': '$limit'},
    ),
  );

  List<String> _ids(Map<String, dynamic> j) => [
    for (final e in (j['paper_ids'] as List? ?? const [])) '$e',
  ];
}
