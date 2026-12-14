import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/scenes/scene_level.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};
final _fixture = File('../fixtures/sample-feed.json').readAsStringSync();

/// Fake API with /archives (answer given by the test) that records feed requests.
class Fake {
  Fake(this.archives, {this.status = 200});
  final String archives;
  final int status;
  final feedCalls = <Uri>[];
  late final PaperApi api = PaperApi(
    client: MockClient((req) async {
      if (req.url.path.endsWith('/archives')) {
        return http.Response(archives, status, headers: _json);
      }
      if (req.url.path.endsWith('/tracks')) {
        return http.Response('[]', 200, headers: _json);
      }
      if (req.url.path.contains('/feed/')) {
        feedCalls.add(req.url);
        return http.Response(_fixture, 200, headers: _json);
      }
      return http.Response('{}', 404);
    }),
    base: 'http://test/v1',
  );
}

const _list =
    '[{"id":"cs","title":"Computer Science","reels":532},'
    '{"id":"math","title":"Mathematics","reels":41},'
    '{"id":"econ","title":"Economics","reels":0}]';

Future<void> open(WidgetTester tester, Fake f, {double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: FeedScreen(api: f.api),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  test(
    'archives() keeps only archives with reels; errors give an empty list',
    () async {
      expect((await Fake(_list).api.archives()).map((a) => a.id), [
        'cs',
        'math',
      ]);
      expect(await Fake('{}', status: 500).api.archives(), isEmpty);
      expect(await Fake('not json').api.archives(), isEmpty);
    },
  );

  test('feed() sends archive= only when one is chosen', () async {
    final f = Fake(_list);
    await f.api.feed('hot');
    await f.api.feed('hot', archive: 'math');
    expect(f.feedCalls.first.queryParameters.containsKey('archive'), isFalse);
    expect(f.feedCalls.last.queryParameters['archive'], 'math');
    expect(f.feedCalls.last.queryParameters['sv'], '$kSceneLevel');
  });

  testWidgets(
    'picker: All topics + archives with reels, picking one filters the feed',
    (tester) async {
      final f = Fake(_list);
      await open(tester, f);
      expect(find.text('All topics'), findsOneWidget);
      expect(find.text('Computer Science'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Mathematics'),
        find.byKey(const ValueKey('archives')),
        const Offset(-100, 0),
      ); // the row scrolls sideways
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('Economics'), findsNothing); // 0 reels: hidden
      await tester.ensureVisible(find.text('Mathematics'));
      await tester.pump();
      await tester.tap(find.text('Mathematics'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(f.feedCalls.last.queryParameters['archive'], 'math');
      // an archive opens across ALL reels (the "new" feed), never Hot/Trending (often empty)
      expect(f.feedCalls.last.path, endsWith('/feed/new'));
      // the header shows the archive as the active feed
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('feed-tabs')),
          matching: find.text('Mathematics'),
        ),
        findsOneWidget,
      );
      expect(find.text('No reels here yet.'), findsNothing);
      expect(
        find.byIcon(Icons.check_rounded),
        findsWidgets,
      ); // selected has a check, not only colour
      await tester.drag(
        find.byKey(const ValueKey('archives')),
        const Offset(600, 0),
      ); // scroll back to the start
      await tester.pump();
      await tester.tap(find.text('All topics'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(f.feedCalls.last.queryParameters.containsKey('archive'), isFalse);
      expect(
        f.feedCalls.last.path,
        endsWith('/feed/hot'),
      ); // back where we were
      await close(tester);
    },
  );

  testWidgets('choosing a feed tab clears the archive', (tester) async {
    final f = Fake(_list);
    await open(tester, f);
    await tester.tap(find.text('Computer Science'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(f.feedCalls.last.queryParameters['archive'], 'cs');
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('feed-tabs')),
        matching: find.text('Trending'),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(f.feedCalls.last.path, endsWith('/feed/trending'));
    expect(f.feedCalls.last.queryParameters.containsKey('archive'), isFalse);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('feed-tabs')),
        matching: find.text('Computer Science'),
      ),
      findsNothing,
    );
    await close(tester);
  });

  testWidgets('no archives (error or empty): the picker is hidden', (
    tester,
  ) async {
    await open(tester, Fake('{}', status: 500));
    expect(find.text('All topics'), findsNothing);
    await close(tester);
  });

  testWidgets('text scale 2.0: picker does not overflow', (tester) async {
    await open(tester, Fake(_list), scale: 2);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
