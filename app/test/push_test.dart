import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/push_service.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_accounts.dart';

class FakePush implements PushBackend {
  FakePush({this.available = true, this.allow = true});
  final bool available, allow;
  int permissionRequests = 0;
  String? launch;
  final opened = StreamController<String>.broadcast();
  final refresh = StreamController<String>.broadcast();

  @override
  Future<bool> init() async => available;
  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<String?> token() async => 'fcm-token-1';
  @override
  Stream<String> get tokenRefreshes => refresh.stream;
  @override
  Stream<String> get openedPapers => opened.stream;
  @override
  Future<String?> launchPaper() async => launch;
}

void main() {
  late FakeAccountsServer server;
  late AuthState auth;
  late FakePush push;
  late List<String> opened;
  late int explained;
  late bool agree;

  PushService service({PushBackend? backend}) => PushService(
    auth: auth,
    backend: backend ?? push,
    platform: 'ios',
    explain: () async {
      explained++;
      return agree;
    },
    openPaper: opened.add,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeAccountsServer();
    auth = AuthState(
      api: server.api,
      store: MemorySessionStore(),
      social: FakeSocial(),
    );
    push = FakePush();
    opened = [];
    explained = 0;
    agree = true;
  });

  Future<void> pumpEvents() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('no Firebase config: push is skipped cleanly', () async {
    final s = service(backend: FakePush(available: false));
    await s.start();
    await auth.verifyEmailCode('me@example.com', '123456');
    await pumpEvents();
    expect(explained, 0);
    expect(server.devices, isEmpty);
    s.dispose();
  });

  test(
    'after sign-in: explanation first, then permission, then register',
    () async {
      final s = service();
      await s.start();
      expect(explained, 0); // signed out: never asks
      await auth.verifyEmailCode('me@example.com', '123456');
      await pumpEvents();
      expect(explained, 1);
      expect(push.permissionRequests, 1);
      expect(server.devices, hasLength(1));
      expect(server.devices.single['fcm_token'], 'fcm-token-1');
      expect(server.devices.single['platform'], 'ios');
      expect(server.devices.single['tz'], isNotEmpty);
      s.dispose();
    },
  );

  test('"Not now" asks nothing of the system and registers nothing', () async {
    agree = false;
    final s = service();
    await s.start();
    await auth.verifyEmailCode('me@example.com', '123456');
    await pumpEvents();
    expect(explained, 1);
    expect(push.permissionRequests, 0);
    expect(server.devices, isEmpty);
    s.dispose();
  });

  test('a refused system permission registers nothing', () async {
    push = FakePush(allow: false);
    final s = service();
    await s.start();
    await auth.verifyEmailCode('me@example.com', '123456');
    await pumpEvents();
    expect(push.permissionRequests, 1);
    expect(server.devices, isEmpty);
    s.dispose();
  });

  test('tapping a notification opens that paper', () async {
    final s = service();
    await s.start();
    push.opened.add('2401.00001');
    await pumpEvents();
    expect(opened, ['2401.00001']);
    s.dispose();

    push.launch = '2401.00002'; // app launched from a notification
    final s2 = service();
    await s2.start();
    expect(opened.last, '2401.00002');
    s2.dispose();
  });

  test('signing out unregisters this device', () async {
    final s = service();
    await s.start();
    await auth.verifyEmailCode('me@example.com', '123456');
    await pumpEvents();
    await auth.signOut();
    expect(server.calls, contains('DELETE /me/devices/fcm-token-1'));
    s.dispose();
  });

  test('deviceTimeZone gives a zone name the server can use', () {
    expect(deviceTimeZone(DateTime.utc(2026)), 'UTC');
    final local = DateTime.now();
    expect(deviceTimeZone(local), isNotEmpty);
  });
}
