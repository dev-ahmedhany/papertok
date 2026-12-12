import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/scene_level.dart';
import 'package:papertok/scenes/scene_view.dart';
import 'package:papertok/scenes/families/canvas.dart';
import 'package:papertok/scenes/families/charts.dart';
import 'package:papertok/scenes/families/core.dart';
import 'package:papertok/scenes/families/explain.dart';
import 'package:papertok/scenes/families/meta.dart';
import 'package:papertok/scenes/families/science.dart';
import 'package:papertok/scenes/families/story.dart';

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

  test('the registry is the merged family maps (core has its 8 types, no type is in two families)', () {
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
    final families = [
      coreScenes,
      chartsScenes,
      explainScenes,
      scienceScenes,
      storyScenes,
      metaScenes,
      canvasScenes,
    ];
    final all = [for (final f in families) ...f.keys];
    expect(all.length, all.toSet().length, reason: 'a type is registered twice');
    expect(sceneRegistry.keys.toSet(), all.toSet());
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
}
