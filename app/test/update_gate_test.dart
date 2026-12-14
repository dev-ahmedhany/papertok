import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/scenes/scene_level.dart';
import 'package:papertok/update/app_config.dart';
import 'package:papertok/update/update_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fake /app-config server that counts requests.
class FakeConfig {
  FakeConfig(this.respond);
  Future<http.Response> Function() respond;
  final requests = <Uri>[];
  late final client = MockClient((req) {
    requests.add(req.url);
    return respond();
  });
}

http.Response json(Map<String, Object?> m) => http.Response(jsonEncode(m), 200);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(
    WidgetTester tester,
    FakeConfig cfg, {
    int build = 5,
    DateTime Function()? now,
    List<String>? opened,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: UpdateGate(
          client: cfg.client,
          buildNumber: () async => build,
          platform: 'android',
          now: now,
          openStore: (u) async => opened?.add(u),
          child: const Scaffold(body: Text('the app')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('asks /app-config with platform and build', (tester) async {
    final cfg = FakeConfig(() async => json({'min_build': 1}));
    await open(tester, cfg, build: 7);
    expect(cfg.requests.single.path, endsWith('/app-config'));
    expect(cfg.requests.single.queryParameters, {
      'platform': 'android',
      'build': '7',
      'sv': '$kSceneLevel',
      'lang': 'en',
    });
  });

  testWidgets('below min_build: blocking page with message and store button', (
    tester,
  ) async {
    final opened = <String>[];
    final cfg = FakeConfig(
      () async => json({
        'min_build': 10,
        'latest_build': 12,
        'message': 'Please update.',
        'store_url': 'https://store/x',
      }),
    );
    await open(tester, cfg, build: 5, opened: opened);
    expect(find.text('Update PaperReels'), findsOneWidget);
    expect(find.text('Please update.'), findsOneWidget);
    expect(find.text('the app'), findsNothing); // blocked
    expect(find.byTooltip('Open the store'), findsOneWidget);
    await tester.tap(find.text('Open the store'));
    await tester.pump();
    expect(opened, ['https://store/x']);
  });

  testWidgets('a message that is not plain text shows the default sentence', (
    tester,
  ) async {
    // the server sent {"title", "body"} before 2026-12-14: it must never be shown as "{title: ...}"
    final cfg = FakeConfig(
      () async => json({
        'min_build': 5,
        'latest_build': 8,
        'message': {'title': 'Update available', 'body': 'Please update.'},
      }),
    );
    await open(tester, cfg, build: 5);
    expect(
      find.textContaining(
        'Update available. A newer version of PaperReels is available.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('{'), findsNothing);
  });

  testWidgets(
    'at min_build, below latest: dismissible banner, once per latest_build',
    (tester) async {
      final cfg = FakeConfig(
        () async =>
            json({'min_build': 5, 'latest_build': 8, 'message': 'New stuff.'}),
      );
      await open(tester, cfg, build: 5);
      expect(find.text('the app'), findsOneWidget); // not blocked
      expect(
        find.textContaining('Update available. New stuff.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Dismiss update notice'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss update notice'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Update available'), findsNothing);

      // Next start, same latest_build: stays quiet.
      await tester.pumpWidget(const SizedBox());
      await open(tester, cfg, build: 5);
      expect(find.textContaining('Update available'), findsNothing);

      // A newer release shows it again.
      cfg.respond = () async => json({'latest_build': 9});
      await tester.pumpWidget(const SizedBox());
      await open(tester, cfg, build: 5);
      expect(find.textContaining('Update available'), findsOneWidget);
    },
  );

  testWidgets('up to date: nothing shown', (tester) async {
    final cfg = FakeConfig(
      () async => json({'min_build': 5, 'latest_build': 5}),
    );
    await open(tester, cfg, build: 5);
    expect(find.text('the app'), findsOneWidget);
    expect(find.textContaining('Update'), findsNothing);
  });

  group('any error opens the app normally', () {
    Future<void> expectOpens(
      WidgetTester tester,
      Future<http.Response> Function() r,
    ) async {
      await open(tester, FakeConfig(r));
      expect(find.text('the app'), findsOneWidget);
      expect(find.textContaining('Update'), findsNothing);
    }

    testWidgets(
      'HTTP 500',
      (t) => expectOpens(t, () async => http.Response('boom', 500)),
    );
    testWidgets(
      'bad JSON',
      (t) => expectOpens(t, () async => http.Response('<html>', 200)),
    );
    testWidgets(
      'JSON that is not an object',
      (t) => expectOpens(t, () async => http.Response('[1]', 200)),
    );
    testWidgets(
      'offline',
      (t) => expectOpens(t, () async => throw http.ClientException('offline')),
    );
    testWidgets('timeout (4 s)', (tester) async {
      final never = Completer<http.Response>();
      await open(tester, FakeConfig(() => never.future));
      expect(find.text('the app'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('the app'), findsOneWidget);
      expect(find.textContaining('Update'), findsNothing);
    });
  });

  testWidgets('re-checks on resume only after 6 hours', (tester) async {
    var t = DateTime(2026, 1, 1, 8);
    final cfg = FakeConfig(() async => json({'min_build': 1}));
    await open(tester, cfg, now: () => t);
    expect(cfg.requests, hasLength(1));

    t = t.add(const Duration(hours: 5, minutes: 59));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(cfg.requests, hasLength(1)); // too soon

    t = t.add(const Duration(minutes: 2));
    cfg.respond = () async => json({'min_build': 50});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(cfg.requests, hasLength(2));
    expect(find.text('Update PaperReels'), findsOneWidget); // now blocked
  });

  testWidgets('store_live from the config is published (default false)', (
    tester,
  ) async {
    storeLive.value = false;
    await open(tester, FakeConfig(() async => json({'min_build': 1})));
    expect(storeLive.value, isFalse);
    SharedPreferences.setMockInitialValues({}); // forget the last check
    await tester.pumpWidget(const SizedBox());
    await open(tester, FakeConfig(() async => json({'store_live': true})));
    expect(storeLive.value, isTrue);
    storeLive.value = false;
  });

  group('AppConfig', () {
    test('store_live is false unless the server says true', () {
      expect(AppConfig.fromJson({}).storeLive, isFalse);
      expect(AppConfig.fromJson({'store_live': 'yes'}).storeLive, isFalse);
      expect(AppConfig.fromJson({'store_live': true}).storeLive, isTrue);
    });
    test('missing fields mean no requirement', () {
      final c = AppConfig.fromJson({});
      expect(c.mustUpdate(1), isFalse);
      expect(c.canUpdate(1), isFalse);
    });
    test('numbers may arrive as strings', () {
      final c = AppConfig.fromJson({'min_build': '4', 'latest_build': 6.0});
      expect(
        [c.mustUpdate(3), c.mustUpdate(4), c.canUpdate(5), c.canUpdate(6)],
        [true, false, true, false],
      );
    });
  });
}
