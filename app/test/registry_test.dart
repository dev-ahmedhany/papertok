import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/accounts_api.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/update/app_config.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/scene_level.dart';
import 'package:papertok/scenes/scene_view.dart';
import 'package:papertok/scenes/families/core.dart';

Scene unknownWithFallback() => Scene.fromJson({
  'type': 'bar_chart',
  'ms': 6000,
  'audio': 'audio/p/1.mp3',
  'audio_ms': 5000,
  'fallback': {
    'type': 'point',
    'icon': 'insights',
    'title': 'T',
    'text': 'Caption',
  },
});

void main() {
  final reported = <String>[];
  setUp(() {
    reported.clear();
    unknownSceneReporter = reported.add;
  });

  test('the registry is the merged family maps (core = 8 types)', () {
    expect(
      coreScenes.keys,
      containsAll([
        'hook',
        'point',
        'stat',
        'compare',
        'steps',
        'quote',
        'why',
        'outro',
      ]),
    );
    expect(
      sceneRegistry.keys.toSet(),
      containsAll(coreScenes.keys),
    ); // other families add more
    expect(knownSceneTypes, sceneRegistry.keys.toSet());
  });

  test('Scene.fromJson reads an embedded fallback, tolerates junk', () {
    expect(unknownWithFallback().fallback!.type, 'point');
    expect(Scene.fromJson({'type': 'x', 'fallback': 'nope'}).fallback, isNull);
  });

  test(
    'unknown type with a fallback plays the fallback, keeping timing and audio',
    () {
      final out = playableScenes([unknownWithFallback()]);
      expect(out.single.type, 'point');
      expect(out.single.ms, 6000);
      expect(out.single.audio, 'audio/p/1.mp3');
      expect(out.single.audioMs, 5000);
      expect(reported, isEmpty); // handled, nothing to report
    },
  );

  testWidgets('buildScene draws the fallback for an unknown type', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: buildScene(unknownWithFallback(), Colors.purple)),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Caption'), findsOneWidget);
  });

  test(
    'a fallback of an unknown type is no help: skipped and reported once',
    () {
      final s = Scene.fromJson({
        'type': 'novel_x',
        'fallback': {'type': 'also_unknown'},
      });
      expect(playableScenes([s, s]), isEmpty);
      expect(reported, ['novel_x']);
    },
  );

  Map<String, dynamic> chain(int unknownHops) {
    var m = <String, dynamic>{'type': 'point', 'title': 'T', 'text': 'x'};
    for (var i = 0; i < unknownHops; i++) {
      m = {'type': 'novel_$i', 'fallback': m};
    }
    return m;
  }

  test('a fallback chain is followed: unknown -> unknown -> point', () {
    final s = Scene.fromJson({
      ...chain(2),
      'ms': 3333,
      'audio': 'audio/a/0.mp3',
    });
    final r = resolveScene(s)!;
    expect(r.type, 'point');
    expect(r.ms, 3333);
    expect(r.audio, 'audio/a/0.mp3');
    expect(playableScenes([s]), hasLength(1));
    expect(reported, isEmpty);
  });

  test('a fallback chain is cut at 5 hops, then skipped and reported', () {
    expect(resolveScene(Scene.fromJson(chain(5))), isNotNull);
    final tooLong = Scene.fromJson(chain(6));
    expect(resolveScene(tooLong), isNull);
    expect(playableScenes([tooLong]), isEmpty);
    expect(reported, ['novel_5']);
  });

  test('every feed and reel request carries sv=kSceneLevel', () async {
    final uris = <Uri>[];
    final client = MockClient((req) async {
      uris.add(req.url);
      return http.Response('{"items":[],"next_cursor":null}', 200);
    });
    final api = PaperApi(client: client, base: 'http://t/v1');
    await api.feed('hot');
    await api.reel('2401.1');
    expect(uris, hasLength(2));
    for (final u in uris) {
      expect(u.queryParameters['sv'], '$kSceneLevel');
    }
    expect(uris[1].path, '/v1/reel/2401.1');
  });

  test(
    'EVERY GET carries sv (so no old cached copy of a URL can be replayed)',
    () async {
      final uris = <Uri>[];
      final client = MockClient((req) async {
        uris.add(req.url);
        return http.Response(
          '{"items":[],"next_cursor":null,"providers":{"email":true}}',
          200,
        );
      });
      final api = PaperApi(client: client, base: 'http://t/v1');
      await api.feed('hot');
      await api.reel('2401.1');
      await api.tracks();
      await api.interest('dentistry');
      await api.interestFeed('dentistry');
      await fetchAppConfig(
        platform: 'web',
        build: 1,
        client: client,
        base: 'http://t/v1',
      );
      final acc = AccountsApi(client: client, base: 'http://t/v1');
      await acc.providers();
      await acc.getLikes('tok');
      await acc.forYou('tok');
      expect(uris, hasLength(9));
      for (final u in uris) {
        expect(u.queryParameters['sv'], '$kSceneLevel', reason: '$u');
      }
    },
  );
}
