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
  'orbit': ['Star with 2 orbiting', 'Planet b · 5 days'],
  'vector_field': ['rotation field', 'Wind circling a storm', 'strength 40'],
  'molecule': ['C2H4O', '4 atoms in a chain'],
  'dna': ['Start of the gene', 'A T G G C G T A C C'],
  'cell': ['animal with 2 parts', 'Nucleus, holds the DNA'],
  'geometry': ['circle', 'radius = 5 cm'],
  'phase_diagram': ['Pressure against Temperature', 'Our sample is in Liquid'],
  'circuit': ['Series circuit of 3 parts', 'battery Battery 9 V'],
  'map_pins': ['2 places', 'Norway (Europe)'],
  'magnitude': ['On a log scale', 'Old method 120 s'],
  'unit_convert': ['10 nm equals a virus is about 100'],
  'coord_plot': ['Response (%) against Dose (mg)', '(10, 20)'],
};

void main() {
  for (final type in spoken.keys) {
    group(type, () {
      SceneHarness.run(type);
      testWidgets('$type: the Semantics label has the caption and the data', (
        tester,
      ) async {
        final sample = SceneHarness.samples(type).first;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 640,
                child: buildScene(Scene.fromJson(sample), Colors.teal),
              ),
            ),
          ),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(
            const Duration(milliseconds: 500),
          ); // let the staggered intro timers finish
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
