import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/feed/saved_screen.dart';
import 'package:papertok/feed/saved_store.dart';
import 'package:papertok/interests/interest.dart';
import 'package:papertok/interests/interest_widgets.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/main.dart';
import 'package:papertok/player/voice.dart';
import 'package:papertok/update/update_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

import 'lang_test.dart' show RecordingApi, quietFeed;
import 'support/fake_accounts.dart';

/// Every UI language on the smallest supported phone (280x560) with text x2.0: the feed, the You
/// sheet with its language list, the interest welcome card, the saved screen and the update gate
/// draw without overflow, with the language's own words; Arabic is right to left.
const small = Size(280, 560);

Future<void> frames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> pumpShell(WidgetTester tester, String code, Widget home) async {
  tester.view.physicalSize = small;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    PaperTokApp(language: LanguageController()..value = code, home: home),
  );
  await frames(tester);
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

http.Client configServer(Map<String, Object?> body) =>
    MockClient((_) async => http.Response(jsonEncode(body), 200));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
  });

  for (final code in appLanguages.keys) {
    final l = lookupAppLocalizations(Locale(code));
    final rtl = code == 'ar';

    group(code, () {
      testWidgets('feed, You sheet and language list: no overflow', (
        tester,
      ) async {
        final server = FakeAccountsServer();
        final auth = AuthState(
          api: server.api,
          store: MemorySessionStore(),
          social: FakeSocial(),
        );
        await pumpShell(
          tester,
          code,
          quietFeed(RecordingApi().api, auth: auth),
        );
        expect(tester.takeException(), isNull, reason: '$code feed');
        expect(find.text(l.feedHot), findsOneWidget);
        // the topic chips sit behind the filter button
        expect(find.text(l.trackAll), findsNothing);
        await toggleTopics(tester);
        await frames(tester);
        expect(tester.takeException(), isNull, reason: '$code topics');
        expect(find.text(l.trackAll), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(FeedScreen))),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );

        await tester.tap(find.byTooltip(l.youSignIn));
        await frames(tester);
        expect(tester.takeException(), isNull, reason: '$code You sheet');
        expect(find.text(l.signInTitle), findsOneWidget);
        expect(find.text(l.continueWithEmail), findsOneWidget);
        // the Language row is at the end of the sheet: scroll to it
        await tester.ensureVisible(find.byKey(const ValueKey('language-row')));
        await frames(tester, 2);
        expect(find.text(appLanguages[code]!), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('language-row')));
        await frames(tester);
        expect(tester.takeException(), isNull, reason: '$code language list');
        for (final c in appLanguages.keys) {
          expect(find.byKey(ValueKey('language-$c')), findsOneWidget);
        }
        await close(tester);
      });

      testWidgets('the email step and an error line: no overflow', (
        tester,
      ) async {
        final server = FakeAccountsServer();
        final auth = AuthState(
          api: server.api,
          store: MemorySessionStore(),
          social: FakeSocial(),
        );
        await pumpShell(
          tester,
          code,
          quietFeed(RecordingApi().api, auth: auth),
        );
        await tester.tap(find.byTooltip(l.youSignIn));
        await frames(tester);
        await tester.ensureVisible(find.text(l.continueWithEmail));
        await frames(tester, 2);
        await tester.tap(find.text(l.continueWithEmail));
        await frames(tester);
        // an empty address: the error line shows
        await tester.ensureVisible(find.text(l.sendCode));
        await frames(tester, 2);
        await tester.tap(find.text(l.sendCode));
        await frames(tester);
        expect(tester.takeException(), isNull, reason: '$code email step');
        expect(find.text(l.errorLine(l.enterValidEmail)), findsOneWidget);
        await close(tester);
      });

      testWidgets('interest welcome card: no overflow', (tester) async {
        await pumpShell(
          tester,
          code,
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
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
        await frames(tester);
        expect(tester.takeException(), isNull, reason: '$code welcome');
        expect(find.text(l.welcomePickedFor('dentists')), findsOneWidget);
        expect(find.text(l.gotIt), findsOneWidget);
        expect(find.text(l.remove), findsOneWidget);
        await close(tester);
      });

      testWidgets('update page and update banner: no overflow', (tester) async {
        await pumpShell(
          tester,
          code,
          UpdateGate(
            client: configServer({'min_build': 9}),
            buildNumber: () async => 5,
            platform: 'android',
            child: const Scaffold(body: SizedBox()),
          ),
        );
        expect(tester.takeException(), isNull, reason: '$code update page');
        expect(find.text(l.updateTitle), findsOneWidget);
        expect(find.text(l.updateDefaultMessage), findsOneWidget);
        expect(find.text(l.updateOpenStore), findsOneWidget);

        await pumpShell(
          tester,
          code,
          UpdateGate(
            key: const ValueKey('banner'),
            client: configServer({'latest_build': 9}),
            buildNumber: () async => 5,
            platform: 'android',
            child: const Scaffold(body: SizedBox()),
          ),
        );
        expect(tester.takeException(), isNull, reason: '$code update banner');
        expect(
          find.text(l.updateBanner(l.updateDefaultMessage)),
          findsOneWidget,
        );
        expect(find.byTooltip(l.dismissUpdate), findsOneWidget);
        await close(tester);
      });

      testWidgets('saved screen (empty): no overflow', (tester) async {
        await pumpShell(
          tester,
          code,
          SavedScreen(api: RecordingApi().api, saved: SavedStore()),
        );
        expect(tester.takeException(), isNull, reason: '$code saved');
        expect(find.text(l.savedTitle), findsOneWidget);
        expect(find.text(l.savedEmpty), findsOneWidget);
        await close(tester);
      });
    });
  }

  group('Arabic is laid out right to left', () {
    testWidgets('top row, topic chips, action column and bottom bar mirror', (
      tester,
    ) async {
      final l = lookupAppLocalizations(const Locale('ar'));
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        PaperTokApp(
          language: LanguageController()..value = 'ar',
          home: quietFeed(RecordingApi().api),
        ),
      );
      await frames(tester);
      // the language button at the right (reading start), the topic filter at the left
      expect(
        tester.getCenter(find.byKey(const ValueKey('language-button'))).dx,
        greaterThan(300),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('filter-button'))).dx,
        lessThan(100),
      );
      // bottom bar: Home at the right, You at the left
      expect(
        tester.getCenter(find.byKey(const ValueKey('nav-0'))).dx,
        greaterThan(250),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('nav-2'))).dx,
        lessThan(140),
      );
      // the reel: action column at the left, caption at the right
      expect(
        tester.getCenter(find.byKey(const ValueKey('reel-actions'))).dx,
        lessThan(100),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('reel-caption'))).right,
        greaterThan(300),
      );
      // the topic chips start from the right
      await toggleTopics(tester);
      await frames(tester);
      final chips = find.byKey(const ValueKey('topics'));
      final all = tester.getRect(
        find.descendant(of: chips, matching: find.text(l.trackAll)),
      );
      final ai = tester.getRect(
        find.descendant(of: chips, matching: find.text(l.trackAi)),
      );
      expect(all.right, greaterThan(ai.right));
      expect(all.right, greaterThan(300));
      // the reel's title (English) keeps its own direction but sits at the right
      final title = find.text(
        'Small Models That Practise on Their Own Mistakes',
      );
      expect(tester.widget<Text>(title).textDirection, TextDirection.ltr);
      expect(tester.widget<Text>(title).textAlign, TextAlign.right);
      await close(tester);
    });
  });
}
