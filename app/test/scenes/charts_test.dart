import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/charts/charts_common.dart';
import 'package:papertok/scenes/families/charts.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

/// Every chart through the shared harness (360x640, text x1 / x2, reduced motion), plus: it is
/// registered, and its screen-reader label carries the caption AND the numbers.
void main() {
  for (final type in chartsScenes.keys) {
    group(type, () {
      SceneHarness.run(type);

      testWidgets('is registered and reads its caption and numbers', (
        tester,
      ) async {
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
        // the label also holds at least one digit from the data (a chart reads its numbers)
        final label = tester
            .getSemantics(
              find
                  .bySemanticsLabel(RegExp(RegExp.escape(scene.str('caption'))))
                  .first,
            )
            .label;
        expect(
          RegExp(r'\d').hasMatch(label.replaceAll(scene.str('caption'), '')),
          isTrue,
          reason: '$type label has no numbers: $label',
        );
        semantics.dispose();
      });

      testWidgets('fits a 900 px wide web column', (tester) async {
        tester.view.physicalSize = const Size(900, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final scene = Scene.fromJson(SceneHarness.samples(type).first);
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: buildScene(scene, Colors.teal))),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  // the one text rule on a canvas: never split a word, shrink to the 12 px floor, then ellipsize
  test('FitLabel never breaks a word and never goes below 12 px', () {
    const style = TextStyle(fontSize: 20);
    final unit = FitLabel(
      '9 min',
      style,
      40,
      TextScaler.noScaling,
      maxLines: 2,
    );
    expect(
      unit.tp.computeLineMetrics().length,
      1,
      reason: '"9 min" stays together',
    );
    final long = FitLabel(
      'Overfitting',
      style,
      30,
      TextScaler.noScaling,
      maxLines: 3,
    );
    expect(long.k * 20, greaterThanOrEqualTo(12 - 1e-9));
    expect(
      long.tp.computeLineMetrics().length,
      1,
      reason: 'a word that cannot fit is cut, not split',
    );
  });
}
