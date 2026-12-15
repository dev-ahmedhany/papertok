import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'feed_test.dart' show fakeApi;

/// Smallest supported screen: 280x560 logical px with text scale 2.0 (Android largest display
/// size + largest font, iPhone SE with large text), and browser zoom 200% on a phone (195x422).
Future<void> open(WidgetTester tester, Size size, double scale) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: FeedScreen(api: fakeApi()),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  for (final size in const [Size(280, 560), Size(195, 422)]) {
    testWidgets(
      '${size.width.toInt()}x${size.height.toInt()}, text x2.0: feed has no broken controls',
      (tester) async {
        await open(tester, size, 2.0);
        expect(tester.takeException(), isNull); // no overflow anywhere

        // 1. tabs are still there (they scroll sideways instead of shrinking to nothing)
        expect(find.byKey(const ValueKey('feed-tabs')), findsOneWidget);
        expect(find.text('Hot'), findsOneWidget);
        final hot = tester.getSize(find.text('Hot'));
        expect(hot.height, greaterThan(20)); // real size, not scaled to a speck

        // 2. no empty badge pill: the track label is spoken (icon-only), not drawn as an empty pill
        final semantics = tester.ensureSemantics();
        expect(tester.getSemantics(find.text('🧠')).label, contains('AI'));
        // 3. the paper button and the action column keep 48 px targets, tooltips and labels
        expect(find.byTooltip('Read on arXiv'), findsOneWidget);
        expect(find.byTooltip('Discuss on alphaXiv'), findsOneWidget);
        expect(find.text('alphaXiv'), findsNothing);
        for (final t in ['Read on arXiv', 'Discuss on alphaXiv']) {
          final box = tester.getSize(find.byTooltip(t));
          expect(box.width, greaterThanOrEqualTo(48), reason: '$t tap target');
          expect(box.height, greaterThanOrEqualTo(48), reason: '$t tap target');
        }
        semantics.dispose();
        await close(tester);
      },
    );
  }

  testWidgets('360x640 at text x1.0: the paper button keeps its text', (
    tester,
  ) async {
    await open(tester, const Size(360, 640), 1.0);
    expect(find.text('Read on arXiv'), findsOneWidget);
    // the action column is icons (with tooltips), like TikTok
    expect(find.byTooltip('Discuss on alphaXiv'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
