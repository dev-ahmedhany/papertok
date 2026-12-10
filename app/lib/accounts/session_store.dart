import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'accounts_api.dart';

/// Where the session token lives between launches.
abstract class SessionStore {
  Future<Session?> read();
  Future<void> write(Session s);
  Future<void> clear();
}

/// Keychain (iOS) / Keystore-backed storage (Android) via flutter_secure_storage.
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _key = 'paperreels_session';

  @override
  Future<Session?> read() async {
    try {
      final raw = await _s.read(key: _key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return Session(
        '${j['token']}',
        Account.fromJson((j['account'] as Map).cast<String, dynamic>()),
      );
    } catch (_) {
      return null; // unreadable = signed out
    }
  }

  @override
  Future<void> write(Session s) async {
    try {
      await _s.write(
        key: _key,
        value: jsonEncode({'token': s.token, 'account': s.account.toJson()}),
      );
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await _s.delete(key: _key);
    } catch (_) {}
  }
}

class MemorySessionStore implements SessionStore {
  Session? session;
  @override
  Future<Session?> read() async => session;
  @override
  Future<void> write(Session s) async => session = s;
  @override
  Future<void> clear() async => session = null;
}
