import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/feed/saved_store.dart';
import 'package:papertok/player/reel_player.dart';
import 'package:papertok/scenes/scene_view.dart';

Reel reelWith(List<Map<String, dynamic>> middle) => Reel.fromJson({
  'paper_id': '1',
  'title': 'T',
  'authors': ['A'],
  'scenes': [
    {'type': 'hook', 'text': 'Hello', 'ms': 2500},
    ...middle,
    {'type': 'outro', 'text': 'Read the paper', 'ms': 2500},
  ],
});

Future<void> play(WidgetTester tester, Reel reel, {int seconds = 12}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ReelPlayer(reel: reel, active: true, saved: SavedStore()),
      ),
    ),
  );
  for (var i = 0; i < seconds * 2; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  testWidgets('a reel containing a quote scene plays without throwing', (
    tester,
  ) async {
    final reel = reelWith([
      {
        'type': 'quote',
        'text': 'Small models can reason.',
        'by': 'Ada Author',
        'ms': 4000,
      },
    ]);
    await play(tester, reel);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown scene types are skipped and reported once', (
    tester,
  ) async {
    final reported = <String>[];
    unknownSceneReporter = reported.add;
    final reel = reelWith([
      {'type': 'hologram', 'ms': 3000},
      {'type': 'hologram', 'ms': 3000},
    ]);
    await play(tester, reel);
    await play(tester, reel); // a second reel with the same type: still once
    expect(tester.takeException(), isNull);
    expect(reported, ['hologram']);
  });

  test('playableScenes drops unknown types, keeps order', () {
    unknownSceneReporter = (_) {};
    final r = reelWith([
      {'type': 'quote', 'text': 'x', 'by': 'y', 'ms': 3000},
      {'type': 'nope', 'ms': 3000},
    ]);
    expect(playableScenes(r.scenes).map((s) => s.type), [
      'hook',
      'quote',
      'outro',
    ]);
  });
}
