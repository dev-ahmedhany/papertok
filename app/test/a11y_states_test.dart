import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/account_sheet.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/interests/interest.dart';
import 'package:papertok/interests/interest_widgets.dart';
import 'package:papertok/player/voice.dart';
import 'package:papertok/theme/theme.dart';
import 'package:papertok/update/update_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'feed_test.dart' show closeFeed;
import 'support/fake_accounts.dart';

/// Audit leftovers: contrast, keyboard order, the update page and the welcome
/// card at 280 px with text x2.0, and the empty / error states of a feed.
double _lum(Color c) {
  double ch(double v) => v <= 0.03928
      ? v / 12.92
      : (((v + 0.055) / 1.055) * ((v + 0.055) / 1.055));
  // good enough for a gate: gamma 2.4 approximated by squaring
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// WCAG contrast of [fg] (with its alpha) over the opaque [bg].
double contrast(Color fg, Color bg) {
  final a = fg.a;
  final mixed = Color.from(
    alpha: 1,
    red: fg.r * a + bg.r * (1 - a),
    green: fg.g * a + bg.g * (1 - a),
    blue: fg.b * a + bg.b * (1 - a),
  );
  final l1 = _lum(mixed), l2 = _lum(bg);
  final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void small(WidgetTester tester, {double w = 280, double h = 560}) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget big(Widget child) => MaterialApp(
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
    child: c!,
  ),
  home: child,
);

Future<void> frames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

PaperApi brokenInterestApi({bool feedDown = true}) => PaperApi(
  client: MockClient((req) async {
    final path = req.url.path.replaceFirst('/v1', '');
    if (path == '/interest/dentistry') {
      return http.Response(
        jsonEncode({
          'slug': 'dentistry',
          'title': 'Dentistry',
          'audience': 'dentists',
          'ready': true,
        }),
        200,
      );
    }
    if (path == '/tracks') return http.Response('[]', 200);
    if (path == '/interest/dentistry/feed' && feedDown) {
      return http.Response('{}', 500);
    }
    return http.Response('{"items":[],"next_cursor":null}', 200);
  }),
  base: 'http://test/v1',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
  });

  group('contrast', () {
    test('secondary text colours reach 4.5:1 on the app background', () {
      final colors = {
        'inactive tab': Colors.white60,
        'offline note': Colors.white54,
        'empty state': Colors.white70,
        'muted role (science/meta)': Colors.white.withValues(alpha: 0.6),
        'muted role (story)': Colors.white60,
        'body white70': Colors.white70,
      };
      colors.forEach((name, c) {
        expect(
          contrast(c, inkBlack),
          greaterThanOrEqualTo(4.5),
          reason: '$name is too faint on inkBlack',
        );
      });
    });

    test('the contrast helper agrees with the known extremes', () {
      expect(contrast(Colors.white, Colors.black), closeTo(21, 0.1));
      expect(contrast(Colors.black, Colors.black), closeTo(1, 0.01));
    });
  });

  group('update page and welcome card at 280x560, text x2.0', () {
    testWidgets('blocking update page: no overflow, button >= 48 px', (
      tester,
    ) async {
      small(tester);
      await tester.pumpWidget(
        big(
          UpdateGate(
            client: MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'min_build': 99,
                  'latest_build': 99,
                  'message': 'This version is too old. Please update.',
                }),
                200,
              ),
            ),
            buildNumber: () async => 5,
            platform: 'android',
            openStore: (_) async {},
            child: const Scaffold(body: Text('the app')),
          ),
        ),
      );
      await frames(tester, 3);
      expect(tester.takeException(), isNull);
      expect(find.text('the app'), findsNothing);
      for (final b in tester.widgetList(find.byType(FilledButton))) {
        expect(
          tester.getSize(find.byWidget(b)).height,
          greaterThanOrEqualTo(48),
        );
      }
    });

    testWidgets('welcome card: no overflow, both buttons reachable', (
      tester,
    ) async {
      small(tester);
      await tester.pumpWidget(
        big(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showInterestWelcome(
                  context,
                  const Interest(
                    slug: 'dentistry',
                    title: 'Dentistry',
                    audience: 'dentists',
                    headline: 'New dental research in 30-second reels',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await frames(tester, 3);
      expect(tester.takeException(), isNull);
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      expect(find.text('Picked for dentists'), findsOneWidget);
      // Esc closes the card (keyboard users)
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester, 3);
      expect(find.text('Got it'), findsNothing);
    });
  });

  group('keyboard', () {
    testWidgets('Tab walks the sign-in sheet from top to bottom', (
      tester,
    ) async {
      small(tester, w: 390, h: 844);
      final auth = AuthState(
        api: FakeAccountsServer().api,
        store: MemorySessionStore(),
        social: FakeSocial(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: AccountSheet(auth: auth)),
          ),
        ),
      );
      await frames(tester, 3);
      // Tab through every control until the focus wraps round to the first.
      final tops = <double>[];
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final top = FocusManager.instance.primaryFocus!.rect.top;
        if (tops.isNotEmpty && top == tops.first) break;
        tops.add(top);
      }
      expect(
        tops.length,
        greaterThanOrEqualTo(2),
        reason: 'buttons not reachable',
      );
      expect(
        tops,
        orderedEquals([...tops]..sort()),
        reason: 'focus jumps around',
      );
    });
  });

  group('feed states', () {
    testWidgets('interest feed down: calm message, Retry, no overflow', (
      tester,
    ) async {
      small(tester);
      await tester.pumpWidget(
        big(
          FeedScreen(
            api: brokenInterestApi(),
            web: true,
            webUri: Uri.parse('https://paperreels.zadcode.com/dentistry'),
          ),
        ),
      );
      await frames(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.text("Couldn't load reels. Check your connection."),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byTooltip('Retry loading reels'), findsOneWidget);
      await closeFeed(tester);
    });

    testWidgets('empty feed says so, without an error tone', (tester) async {
      small(tester);
      await tester.pumpWidget(
        big(
          FeedScreen(
            api: brokenInterestApi(feedDown: false),
            web: true,
            webUri: Uri.parse('https://paperreels.zadcode.com/dentistry'),
          ),
        ),
      );
      await frames(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('No reels here yet.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      await closeFeed(tester);
    });
  });
}
