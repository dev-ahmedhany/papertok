import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Helpers for the TikTok-style feed screen: one top row (language, tabs, topic filter), the topic
/// row behind the filter button, and the bottom bar Home · Saved · You.

/// Opens (or closes) the row of topic chips under the top row.
Future<void> toggleTopics(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('filter-button')));
  // the row slides open (AnimatedSize): let the animation start, then finish
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

/// The bottom bar: 0 Home (reels), 1 Saved, 2 You.
Future<void> goTab(WidgetTester tester, int i) async {
  await tester.tap(find.byKey(ValueKey('nav-$i')));
  await tester.pump(const Duration(milliseconds: 300));
}

/// True while the reel on screen shows the big play sign (paused or held).
bool pausedShown(WidgetTester tester) {
  final o = tester.widget<AnimatedOpacity>(
    find
        .ancestor(
          of: find.byKey(const ValueKey('reel-paused')),
          matching: find.byType(AnimatedOpacity),
        )
        .first,
  );
  return o.opacity == 1;
}
