import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/core_common.dart';
import 'package:papertok/scenes/families/core.dart';
import 'package:papertok/scenes/hook_scene.dart';
import 'package:papertok/scenes/scene_view.dart';

import 'support/scene_harness.dart';

/// The 8 core scenes through the shared harness (360x640, text x1 / x2, reduced motion).
void main() {
  for (final type in coreScenes.keys) {
    group(type, () => SceneHarness.run(type, locales: sceneTestLocales));
  }

  // Chinese and Japanese have no spaces between words: a whole sentence must not count as one
  // "longest word" (the font would shrink to the floor and the text be cut to one line).
  test('a CJK sentence breaks between characters, a Latin word never', () {
    expect(unbreakableRuns('GPU使用 km/s'), ['GPU', '使', '用', 'km/s']);
    expect(unbreakableRuns('9\u00a0min tests'), ['9\u00a0min', 'tests']);
    expect(hookWords('小さなモデルでも、大きなモデルに勝てる。'), ['小さなモデルでも、', '大きなモデルに勝てる。']);
    expect(hookWords('Small models win'), ['Small', 'models', 'win']);
  });

  testWidgets('hook: a Japanese hook keeps its big type and wraps', (t) async {
    const text = '小さなモデルでも、大きなモデルに勝てることが分かった。驚きの結果だ。';
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: buildScene(
            Scene.fromJson({'type': 'hook', 'text': text, 'ms': 4000}),
            Colors.purple,
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 3));
    expect(t.takeException(), isNull);
    final texts = t.widgetList<Text>(find.byType(Text)).toList();
    expect(texts.length, 3); // three phrases
    for (final w in texts) {
      expect(w.style!.fontSize, 46); // not shrunk
      expect(w.maxLines, 3); // a phrase may wrap
    }
  });
}
