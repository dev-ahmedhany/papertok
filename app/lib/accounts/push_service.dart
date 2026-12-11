import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accounts_config.dart';
import 'auth_state.dart';

/// The little part of Firebase Cloud Messaging we use, so tests can plug in a fake.
abstract class PushBackend {
  /// false = push is not available in this build (no Firebase config): skip cleanly.
  Future<bool> init();
  Future<bool> requestPermission();
  Future<String?> token();
  Stream<String> get tokenRefreshes;

  /// Paper ids from notifications the user tapped (app in background).
  Stream<String> get openedPapers;

  /// The paper of the notification that launched the app, if any.
  Future<String?> launchPaper();
}

/// Real FCM. Firebase is only initialised in builds made with the config files present
/// (tool/build_release.sh sets FIREBASE_ENABLED); anything else = push silently off.
class FirebasePushBackend implements PushBackend {
  @override
  Future<bool> init() async {
    if (!firebaseEnabled) return false;
    try {
      await Firebase.initializeApp();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    final s = await FirebaseMessaging.instance.requestPermission();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }

  // getToken / onTokenRefresh are marked deprecated in favour of Firebase Installation IDs,
  // but our server sends through FCM HTTP v1 to registration tokens, so we still need these.
  @override
  // ignore: deprecated_member_use
  Future<String?> token() => FirebaseMessaging.instance.getToken();

  @override
  Stream<String> get tokenRefreshes =>
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh;

  String? _paper(RemoteMessage m) {
    final id = m.data['paper_id'];
    return id == null || '$id'.isEmpty ? null : '$id';
  }

  @override
  Stream<String> get openedPapers => FirebaseMessaging.onMessageOpenedApp
      .map(_paper)
      .where((id) => id != null)
      .cast<String>();

  @override
  Future<String?> launchPaper() async {
    final m = await FirebaseMessaging.instance.getInitialMessage();
    return m == null ? null : _paper(m);
  }
}

/// A best-effort IANA zone name for the server's "once per local day" rule. Dart only
/// exposes an abbreviation, so unless it already is an IANA name we use the fixed-offset
/// `Etc/GMT±N` zone (right for whole-hour zones, off by an hour while DST differs).
String deviceTimeZone([DateTime? now]) {
  final t = now ?? DateTime.now();
  if (t.timeZoneName.contains('/')) return t.timeZoneName;
  final minutes = t.timeZoneOffset.inMinutes;
  if (minutes == 0) return 'UTC';
  if (minutes % 60 != 0) return 'UTC'; // half-hour zones: fall back to UTC
  final hours = minutes ~/ 60;
  return 'Etc/GMT${hours > 0 ? '-' : '+'}${hours.abs()}';
}

/// Daily "top paper" notification: after sign-in, ask (with an explanation first), then
/// register the FCM token with the server. Tapping a notification opens that paper.
class PushService {
  PushService({
    required this.auth,
    PushBackend? backend,
    required this.explain,
    required this.openPaper,
    this.platform,
  }) : backend = backend ?? FirebasePushBackend();

  final AuthState auth;
  final PushBackend backend;

  /// Shows the in-app explanation; true = the user agreed to be asked by the system.
  final Future<bool> Function() explain;
  final void Function(String paperId) openPaper;
  final String?
  platform; // 'android' | 'ios'; default from the running platform

  static const askedKey = 'push_asked';
  bool _available = false;
  bool _wasSignedIn = false;
  String? _registered;
  final _subs = <StreamSubscription<dynamic>>[];

  String get _platform =>
      platform ??
      (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android');

  Future<void> start() async {
    _available = await backend.init();
    if (!_available) return;
    _subs.add(backend.openedPapers.listen(openPaper));
    _subs.add(backend.tokenRefreshes.listen((t) => _register(t)));
    final launch = await backend.launchPaper();
    if (launch != null) openPaper(launch);
    _wasSignedIn = auth.signedIn;
    auth.onBeforeSignOut = _unregister;
    auth.addListener(_onAuth);
    if (auth.signedIn) await _registerIfAllowed();
  }

  void _onAuth() {
    final now = auth.signedIn;
    if (now && !_wasSignedIn) offerAfterSignIn();
    _wasSignedIn = now;
  }

  /// Asked once per install: explanation dialog, then the system permission prompt.
  Future<void> offerAfterSignIn() async {
    if (!_available || !auth.signedIn) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(askedKey) ?? false) return _registerIfAllowed();
    if (!await explain()) return; // "Not now": we may ask again next sign-in
    await prefs.setBool(askedKey, true);
    if (!await backend.requestPermission()) return;
    await _registerIfAllowed();
  }

  /// Re-registers silently when the user already said yes on an earlier launch.
  Future<void> _registerIfAllowed() async {
    try {
      final t = await backend.token();
      if (t != null) await _register(t);
    } catch (_) {}
  }

  Future<void> _register(String fcmToken) async {
    final session = auth.token;
    if (session == null) return;
    try {
      await auth.api.addDevice(
        session,
        fcmToken: fcmToken,
        platform: _platform,
        tz: deviceTimeZone(),
      );
      _registered = fcmToken;
    } catch (_) {}
  }

  Future<void> _unregister() async {
    final session = auth.token, t = _registered;
    if (session == null || t == null) return;
    try {
      await auth.api.removeDevice(session, t);
    } catch (_) {}
    _registered = null;
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    if (_available) {
      auth.removeListener(_onAuth);
      auth.onBeforeSignOut = null;
    }
  }
}
