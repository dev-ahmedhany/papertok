import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/scenes/scene_view.dart';

Widget host(Scene s) => MaterialApp(
  home: Scaffold(
    body: SizedBox(
      width: 390,
      height: 780,
      child: buildScene(s, Colors.purple),
    ),
  ),
);

void main() {
  final scenes = <Scene>[
    const Scene(
      type: 'hook',
      ms: 3500,
      data: {'text': 'What if a tiny model could win?'},
    ),
    const Scene(
      type: 'point',
      ms: 5000,
      data: {
        'icon': 'psychology',
        'title': 'The trick',
        'text': 'It learns from mistakes.',
      },
    ),
    const Scene(
      type: 'stat',
      ms: 4000,
      data: {'value': '98.5%', 'label': 'accuracy on maths'},
    ),
    const Scene(
      type: 'compare',
      ms: 5000,
      data: {
        'before_label': 'Before',
        'before': 'Big model',
        'after_label': 'Now',
        'after': 'Tiny model',
      },
    ),
    const Scene(
      type: 'steps',
      ms: 5000,
      data: {
        'title': 'How it works',
        'items': ['Try', 'Check', 'Learn'],
      },
    ),
    const Scene(type: 'why', ms: 4500, data: {'text': 'Reasoning on a phone.'}),
    const Scene(type: 'outro', ms: 3000, data: {'text': 'Read the paper'}),
  ];

  for (final s in scenes) {
    testWidgets('${s.type} scene renders and settles', (tester) async {
      await tester.pumpWidget(host(s));
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
      expect(find.byType(Semantics), findsWidgets);
    });
  }

  testWidgets('reduced motion still renders every scene', (tester) async {
    for (final s in scenes) {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: host(s),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('stat counts up to its final value', (tester) async {
    await tester.pumpWidget(host(scenes[2]));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('98.5%'), findsOneWidget);
  });

  testWidgets('quote scene renders text and attribution', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const Scene(
          type: 'quote',
          ms: 4000,
          data: {'text': 'Small models can reason.', 'by': 'Ada Author'},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    expect(find.text('— Ada Author'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Quote: Small models can reason. — by Ada Author'),
      findsOneWidget,
    );
    handle.dispose();
  });

  test('unknown scene type never throws', () {
    unknownSceneReporter = (_) {};
    expect(
      buildScene(const Scene(type: 'hologram', ms: 4000), Colors.purple),
      isA<SizedBox>(),
    );
  });
}
