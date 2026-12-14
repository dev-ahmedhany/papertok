import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/gallery/fallback.dart';
import 'package:papertok/gallery/gallery_screen.dart';

void main() {
  test('fallback templates fill fields, defaults, list items and truncate', () {
    final out = renderFallback(
      {
        'type': 'point',
        'title': '{by|From the paper}',
        'text': '{items.0} → {items.1} {items.9}',
      },
      {
        'items': ['A', 'B'],
        'by': '',
        'ms': 3000,
      },
    );
    expect(out['title'], 'From the paper');
    expect(out['text'], 'A → B ');
    expect(out['ms'], 3000);
    expect(truncateWords('one two three four', 10), 'one two…');
  });

  testWidgets(
    'gallery lists the core scenes with a fallback each, at text scale 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: GalleryScreen()));
      // the catalog asset is big now (98 scenes with samples): give the real loader time
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('CORE · 8 SCENES'), findsOneWidget);
      expect(find.byKey(const ValueKey('gallery-hook')), findsOneWidget);
      await tester.tap(find.text('2.0'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byType(Switch));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Fallback'), findsWidgets);
      await tester.pumpWidget(
        const SizedBox(),
      ); // unmount so animation timers finish
      await tester.pump(const Duration(seconds: 10));
    },
  );
}
