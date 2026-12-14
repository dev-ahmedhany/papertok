import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/families/explain.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

/// Every explain scene through the shared harness (360x640, text x1 / x2, reduced motion),
/// plus: it is registered, and its screen-reader label carries the caption.
void main() {
  for (final type in explainScenes.keys) {
    group(type, () {
      SceneHarness.run(type, locales: sceneTestLocales);

      testWidgets('is in the registry and reads its caption', (tester) async {
        final semantics = tester.ensureSemantics();
        final scene = Scene.fromJson(SceneHarness.samples(type).first);
        expect(sceneRegistry.containsKey(type), isTrue);
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: buildScene(scene, Colors.purple))),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(scene.str('caption')))),
          findsWidgets,
        );
        semantics.dispose();
      });
    });
  }
}
