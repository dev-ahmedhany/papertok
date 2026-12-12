import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

/// Every science scene type through the shared harness: 360x640, text scale 1.0 and 2.0,
/// with and without reduced motion, no overflow, a Semantics label.
/// What each type's Semantics label must say besides the caption (a chart "reads" its numbers).
const spoken = <String, List<String>>{
  'equation': ['E = mc²', 'energy'],
  'network': ['4 nodes', 'Drug to Gene A'],
  'neural_net': ['3 layers', 'Input 784', 'Output 10'],
  'matrix': ['2 by 2 matrix', 'Healthy: 90, 10'],
  'distribution': ['normal distribution', 'mean 72', 'spread 8'],
  'wave': ['sine wave', 'frequency 50 Hz', 'amplitude 3'],
};

void main() {
  for (final type in spoken.keys) {
    group(type, () {
      SceneHarness.run(type);
      testWidgets('$type: the Semantics label has the caption and the data', (tester) async {
        final sample = SceneHarness.samples(type).first;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(width: 360, height: 640, child: buildScene(Scene.fromJson(sample), Colors.teal)),
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500)); // let the staggered intro timers finish
        }
        final labels = tester
            .widgetList<Semantics>(find.byType(Semantics))
            .map((s) => s.properties.label ?? '')
            .where((l) => l.isNotEmpty)
            .join(' | ');
        expect(labels, contains(sample['caption'] as String));
        for (final part in spoken[type]!) {
          expect(labels, contains(part));
        }
      });
    });
  }
}
