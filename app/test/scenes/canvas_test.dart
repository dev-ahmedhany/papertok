import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/canvas/canvas_model.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

void main() {
  SceneHarness.run('canvas', locales: sceneTestLocales);

  testWidgets('the screen reader label has the caption and the numbers shown', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final scene = Scene.fromJson(SceneHarness.samples('canvas').first);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: buildScene(scene, Colors.purple))),
    );
    await tester.pump(const Duration(seconds: 5));
    final label = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .map((w) => w.properties.label ?? '')
        .firstWhere((l) => l.contains('Children in the trial'));
    expect(
      label,
      allOf(
        contains('32%'),
        contains('Control group 2.5'),
        contains('Treated group 1.7'),
      ),
    );
    handle.dispose();
  });

  test('canvas is registered', () {
    expect(knownSceneTypes, contains('canvas'));
  });

  test('parsing drops primitives that cannot be drawn and clamps the rest', () {
    final scene = Scene.fromJson({
      'type': 'canvas',
      'ms': 4000,
      'items': [
        {'prim': 'text', 'x': 0, 'y': 0}, // no text
        {'prim': 'bar', 'x': 0, 'y': 1}, // no value
        {'prim': 'arrow', 'x': 0, 'y': 1}, // no end
        {'prim': 'blob', 'x': 1, 'y': 1}, // unknown kind
        {
          'prim': 'text',
          'x': 50,
          'y': -3,
          'w': 99,
          'text': 'ok',
          'role': 'pink',
        },
      ],
    });
    final p = parsePrims(scene);
    expect(p, hasLength(1));
    expect(p.first.x, gridCols - 1);
    expect(p.first.y, 0);
    expect(p.first.w, 1);
    expect(p.first.role, 'accent');
  });

  test('keyframes interpolate and hold at both ends', () {
    const p = Prim(
      kind: 'text',
      x: 0,
      y: 0,
      w: 1,
      h: 1,
      text: 'a',
      keys: [
        Keyframe(0.2, opacity: 0, scale: 0.5),
        Keyframe(0.6, opacity: 1, scale: 1.5),
      ],
    );
    expect(poseAt(p, 0, 0, 1).opacity, 0);
    expect(poseAt(p, 0.4, 0, 1).opacity, closeTo(0.5, 1e-9));
    expect(poseAt(p, 0.4, 0, 1).scale, closeTo(1.0, 1e-9));
    expect(poseAt(p, 1, 0, 1).opacity, 1);
  });

  test('without keyframes primitives fade in one after the other, all visible at the end', () {
    const p = Prim(kind: 'text', x: 0, y: 0, w: 1, h: 1, text: 'a');
    expect(poseAt(p, 0, 3, 4).opacity, 0);
    expect(poseAt(p, 1, 3, 4).opacity, 1);
  });

  test('at most 24 primitives are read', () {
    final scene = Scene.fromJson({
      'type': 'canvas',
      'ms': 4000,
      'items': [
        for (var i = 0; i < 40; i++)
          {'prim': 'text', 'x': 0, 'y': 0, 'text': 'n$i'},
      ],
    });
    expect(parsePrims(scene), hasLength(maxPrims));
  });

  test('number formatting keeps the decimals of the abstract', () {
    expect(formatNumber(32, 32), '32');
    expect(formatNumber(2.5, 2.5), '2.5');
    expect(formatNumber(1.234, 1.234), '1.234');
    expect(formatNumber(3.0, 3.0), '3');
  });
}
