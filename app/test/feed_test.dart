import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/player/reel_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};
final _fixture = File('../fixtures/sample-feed.json').readAsStringSync();

/// A fake API: serves the fixture feed and the given /tracks response.
PaperApi fakeApi({int tracksStatus = 200}) => PaperApi(
  client: MockClient((req) async {
    if (req.url.path.endsWith('/tracks')) {
      return http.Response(
        tracksStatus == 200
            ? '[{"id":"ai","title":"AI"},{"id":"x","title":"Quantum"}]'
            : '{}',
        tracksStatus,
        headers: _json,
      );
    }
    if (req.url.path.contains('/feed/')) {
      return http.Response(_fixture, 200, headers: _json);
    }
    if (req.url.path.contains('/reel/')) {
      final id = req.url.pathSegments.last;
      final items = (jsonDecode(_fixture) as Map)['items'] as List;
      final hit = items.where((r) => (r as Map)['paper_id'] == id);
      return hit.isEmpty
          ? http.Response('{}', 404)
          : http.Response(jsonEncode(hit.first), 200, headers: _json);
    }
    return http.Response('{}', 404);
  }),
  base: 'http://test/v1',
);

Future<void> openFeed(
  WidgetTester tester, {
  PaperApi? api,
  AuthState? auth,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: FeedScreen(api: api ?? fakeApi(), auth: auth),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> closeFeed(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('tracks', () {
    test('come from /v1/tracks', () async {
      final t = await fakeApi().tracks();
      expect(t.map((e) => e.title), ['AI', 'Quantum']);
    });

    test('fall back to the fixed list when the call fails', () async {
      final t = await fakeApi(tracksStatus: 500).tracks();
      expect(t.length, defaultTracks.length);
      expect(t.first.id, 'ai');
    });
  });

  testWidgets('track chips are loaded from the API', (tester) async {
    await openFeed(tester);
    expect(find.text('Quantum'), findsNothing); // behind the filter button
    await toggleTopics(tester);
    expect(find.text('Quantum'), findsOneWidget);
    expect(
      find.text('Security'),
      findsNothing,
    ); // the API list replaced the fallback
    await closeFeed(tester);
  });

  testWidgets('Down / Up keys move between reels', (tester) async {
    await openFeed(tester);
    expect(
      find.text('Small Models That Practise on Their Own Mistakes'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Offline demo'),
      findsNothing,
    ); // really served by the (fake) API
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Catching Phishing Pages Before They Load'),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Small Models That Practise on Their Own Mistakes'),
      findsOneWidget,
    );
    await closeFeed(tester);
  });

  testWidgets('Left / Right keys move between scenes', (tester) async {
    final handle = tester.ensureSemantics();
    await openFeed(tester);
    expect(find.bySemanticsLabel(RegExp('Scene 1 of 7')), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel(RegExp('Scene 2 of 7')), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel(RegExp('Scene 1 of 7')), findsWidgets);
    await closeFeed(tester);
    handle.dispose();
  });

  testWidgets('one wheel flick = one reel, even with many events', (
    tester,
  ) async {
    await openFeed(tester);
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(const Offset(195, 400));
    for (var i = 0; i < 5; i++) {
      await tester.sendEventToBinding(
        mouse.scroll(
          const Offset(0, 120),
          timeStamp: Duration(milliseconds: 20 * i),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Catching Phishing Pages Before They Load'),
      findsOneWidget,
    );
    // Wheel quiet for a moment, then another flick goes back up.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.sendEventToBinding(
      mouse.scroll(
        const Offset(0, -120),
        timeStamp: const Duration(seconds: 3),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Small Models That Practise on Their Own Mistakes'),
      findsOneWidget,
    );
    await closeFeed(tester);
  });

  testWidgets('Saved screen lists bookmarked reels and opens one', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'saved_reels': ['0000.00002'],
    });
    await openFeed(tester);
    await tester.tap(find.byTooltip('Saved reels'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Catching Phishing Pages Before They Load'),
      findsOneWidget,
    );
    expect(
      find.text('Small Models That Practise on Their Own Mistakes'),
      findsNothing,
    );

    await tester.tap(find.text('Catching Phishing Pages Before They Load'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byTooltip('Back to saved reels'), findsOneWidget);
    expect(find.byType(ReelPlayer), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('Saved screen shows an empty state', (tester) async {
    await openFeed(tester);
    await tester.tap(find.byTooltip('Saved reels'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('accessibility: scene text, labelled buttons, live regions', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await openFeed(tester);
    // The hook text is announced as a live region.
    final hook = tester.getSemantics(
      find
          .bySemanticsLabel(RegExp('What if a tiny model could out-think'))
          .first,
    );
    expect(hook.flagsCollection.isLiveRegion, isTrue);
    for (final label in [
      'Voice off',
      'Like',
      'Save',
      'Share',
      'Saved reels',
      'Read on arXiv',
      'Discuss on alphaXiv',
      'Filter by topic',
      'Language: English',
      'Home',
      'You (sign in)',
    ]) {
      expect(find.bySemanticsLabel(label), findsWidgets, reason: label);
    }
    await closeFeed(tester);
    handle.dispose();
  });

  testWidgets('play sign and swipe-up prompt never overlap', (tester) async {
    await openFeed(tester);
    // Jump to the last scene, then pause.
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight); // end of reel
    await tester.pump(const Duration(milliseconds: 300));
    // Space would replay a finished reel, so hold (long-press) to show the play sign.
    final hold = await tester.startGesture(
      tester.getCenter(find.byType(Scaffold)),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(pausedShown(tester), isTrue);
    final prompt = tester.getRect(find.text('Swipe up for the next paper'));
    final sign = tester.getRect(find.byKey(const ValueKey('reel-paused')));
    expect(prompt.overlaps(sign), isFalse);
    await hold.up();
    await closeFeed(tester);
  });

  testWidgets('Space on a finished reel replays it from scene 1', (
    tester,
  ) async {
    await openFeed(tester);
    for (var i = 0; i < 7; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Swipe up for the next paper'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Swipe up for the next paper'), findsNothing);
    expect(pausedShown(tester), isFalse);
    expect(find.bySemanticsLabel(RegExp('Scene 1 of')), findsWidgets);
    // A second Space now really pauses.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 300));
    expect(pausedShown(tester), isTrue);
    await closeFeed(tester);
  });

  testWidgets('Empty feed shows a Retry button with a tooltip', (tester) async {
    final api = PaperApi(
      base: 'http://test/v1',
      client: MockClient((req) async {
        if (req.url.path.endsWith('/tracks')) {
          return http.Response(
            '[{"id":"x","title":"Quantum"}]',
            200,
            headers: _json,
          );
        }
        final empty = req.url.queryParameters.containsKey('track');
        return http.Response(
          empty ? '{"items":[],"next_cursor":null}' : _fixture,
          200,
          headers: _json,
        );
      }),
    );
    await openFeed(tester, api: api);
    await toggleTopics(tester);
    await tester.tap(find.text('Quantum'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('No reels here yet.'), findsOneWidget);
    expect(find.byTooltip('Retry loading reels'), findsOneWidget);
    // The topic row closed; the filter button names the topic (and shows a dot).
    expect(find.byTooltip('Filter by topic, now: Quantum'), findsOneWidget);
    expect(find.byKey(const ValueKey('filter-dot')), findsOneWidget);
    await closeFeed(tester);
  });
}
