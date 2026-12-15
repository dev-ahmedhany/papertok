import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/accounts_api.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/interests/link_sources.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/main.dart';
import 'package:papertok/player/voice.dart';
import 'package:papertok/update/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

import 'support/fake_accounts.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};
final _fixture = File('../fixtures/sample-feed.json').readAsStringSync();

/// A content API that records every URL and answers like the server.
class RecordingApi {
  final uris = <Uri>[];
  late final client = MockClient((req) async {
    uris.add(req.url);
    final p = req.url.path;
    if (p.endsWith('/tracks')) {
      return http.Response('[{"id":"ai","title":"AI"}]', 200, headers: _json);
    }
    if (p.endsWith('/archives')) {
      return http.Response(
        '[{"id":"cs","title":"Computer Science","reels":3}]',
        200,
        headers: _json,
      );
    }
    if (p.contains('/feed')) {
      return http.Response(_fixture, 200, headers: _json);
    }
    if (p.contains('/interest/')) {
      return http.Response(
        jsonEncode({
          'slug': 'dentistry',
          'title': 'Dentistry',
          'lang': req.url.queryParameters['lang'],
        }),
        200,
        headers: _json,
      );
    }
    return http.Response('{}', 404);
  });
  late final api = PaperApi(client: client, base: 'http://test/v1');
}

/// No App Links / install referrer in tests (the real plugins are not there).
class NoLinks implements AppLinkSource {
  @override
  Future<Uri?> initial() async => null;
  @override
  Stream<Uri> get stream => const Stream.empty();
}

class NoReferrer implements ReferrerSource {
  @override
  Future<String?> read() async => null;
}

/// The feed on fakes only.
FeedScreen quietFeed(
  PaperApi api, {
  AuthState? auth,
  LanguageController? language,
}) => FeedScreen(
  api: api,
  auth: auth,
  language: language,
  links: NoLinks(),
  referrer: NoReferrer(),
  web: false,
);

/// The app shell (locale resolution, delegates, the Language setting) around a feed on fakes.
Future<void> openApp(
  WidgetTester tester, {
  required LanguageController language,
  required RecordingApi content,
  required AuthState auth,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PaperTokApp(
      language: language,
      home: quietFeed(content.api, auth: auth, language: language),
    ),
  );
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  late FakeAccountsServer server;
  late AuthState auth;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
    server = FakeAccountsServer();
    auth = AuthState(
      api: server.api,
      store: MemorySessionStore(),
      social: FakeSocial(),
    );
  });

  group('every API request carries lang=', () {
    test(
      'content API: feeds, reel, interests, interest feed, archives, tracks',
      () async {
        final r = RecordingApi();
        r.api.lang = 'ar';
        await r.api.feed('hot', track: 'ai', archive: 'cs');
        await r.api.reel('0000.00001');
        await r.api.interest('dentistry');
        await r.api.interestFeed('dentistry');
        await r.api.archives();
        await r.api.tracks();
        await r.api.reelsByIds(['0000.00002']);
        expect(r.uris, hasLength(7));
        for (final u in r.uris) {
          expect(u.queryParameters['lang'], 'ar', reason: '$u');
          expect(u.queryParameters['sv'], isNotNull, reason: '$u');
        }
      },
    );

    test('accounts API: every method, and the /recommend body', () async {
      final uris = <Uri>[];
      final bodies = <Map<String, dynamic>>[];
      final client = MockClient((req) async {
        uris.add(req.url);
        if (req.body.isNotEmpty) {
          bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
        }
        return http.Response(
          '{"items":[],"next_cursor":null,"paper_ids":[],"interests":[],'
          '"token":"t","account":{"id":"1","email":"a@b.c"}}',
          200,
        );
      });
      final a = AccountsApi(client: client, base: 'http://t/v1', lang: 'ja');
      await a.providers();
      await a.recommend(['2401.1'], ['2401.2'], cursor: 2);
      await a.emailStart('a@b.c');
      await a.emailVerify('a@b.c', '123456');
      await a.google('id');
      await a.me('t');
      await a.getSaved('t');
      await a.putSaved('t', ['x']);
      await a.getLikes('t');
      await a.like('t', 'x');
      await a.unlike('t', 'x');
      await a.getInterests('t');
      await a.putInterests('t', ['dentistry']);
      await a.forYou('t');
      await a.addDevice(
        't',
        fcmToken: 'f' * 30,
        platform: 'android',
        tz: 'UTC',
      );
      await a.removeDevice('t', 'f' * 30);
      await a.logout('t');
      await a.deleteMe('t');
      expect(uris, hasLength(18));
      for (final u in uris) {
        expect(u.queryParameters['lang'], 'ja', reason: '$u');
      }
      final rec = bodies.first;
      expect(rec['lang'], 'ja');
      // the server reads the device likes as `liked`
      expect(rec['liked'], ['2401.1']);
      expect(rec['seen'], ['2401.2']);
      expect(rec['cursor'], 2);
    });

    test('app-config asks in the UI language', () async {
      final uris = <Uri>[];
      final client = MockClient((req) async {
        uris.add(req.url);
        return http.Response('{}', 200);
      });
      await fetchAppConfig(
        platform: 'web',
        build: 1,
        client: client,
        base: 'http://t/v1',
        lang: 'hi',
      );
      expect(uris.single.queryParameters['lang'], 'hi');
    });

    testWidgets('the feed sends the UI language from its very first request', (
      tester,
    ) async {
      final language = LanguageController()..value = 'de';
      final content = RecordingApi();
      await openApp(tester, language: language, content: content, auth: auth);
      expect(content.uris, isNotEmpty);
      for (final u in content.uris) {
        expect(u.queryParameters['lang'], 'de', reason: '$u');
      }
      final de = lookupAppLocalizations(const Locale('de'));
      expect(find.text(de.feedHot), findsOneWidget);
      await close(tester);
    });
  });

  group('the Language row in the You sheet', () {
    testWidgets(
      'switches the UI and the lang= of every request, and is stored',
      (tester) async {
        final language = LanguageController();
        final content = RecordingApi();
        await openApp(tester, language: language, content: content, auth: auth);
        final en = lookupAppLocalizations(const Locale('en'));
        expect(find.text(en.feedHot), findsOneWidget);
        expect(
          content.uris.every((u) => u.queryParameters['lang'] == 'en'),
          isTrue,
        );

        await tester.tap(find.byTooltip(en.youSignIn));
        await settle(tester);
        expect(find.text(en.language), findsOneWidget);
        expect(
          find.text('English'),
          findsOneWidget,
        ); // the current language, in its own name
        await tester.tap(find.byKey(const ValueKey('language-row')));
        await settle(tester);
        // the ten languages, each in its own script; English is checked
        for (final name in appLanguages.values) {
          expect(find.text(name), findsWidgets, reason: name);
        }
        final before = content.uris.length;
        await tester.tap(find.byKey(const ValueKey('language-es')));
        await settle(tester);

        expect(language.value, 'es');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(LanguageController.prefsKey), 'es');
        final es = lookupAppLocalizations(const Locale('es'));
        // the You tab is still open, now in Spanish
        expect(find.text(es.language), findsOneWidget);
        expect(find.text('Español'), findsOneWidget);
        // the feed asked again, in Spanish
        final after = content.uris.sublist(before);
        expect(after.where((u) => u.path.contains('/feed/')), isNotEmpty);
        for (final u in after) {
          expect(u.queryParameters['lang'], 'es', reason: '$u');
        }
        expect(auth.api.lang, 'es');

        await goTab(tester, 0); // Home
        await settle(tester);
        expect(find.text(es.feedHot), findsOneWidget);
        // the 🌐 button in the top row says the language too, and opens the same list
        expect(find.byTooltip(es.languageRowLabel('Español')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('language-button')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey('language-en')));
        await settle(tester);
        expect(language.value, 'en');
        expect(find.text(en.feedHot), findsOneWidget);
        await close(tester);
      },
    );

    testWidgets('For you (signed out) asks /recommend in the UI language', (
      tester,
    ) async {
      final language = LanguageController()..value = 'fr';
      final content = RecordingApi();
      await openApp(tester, language: language, content: content, auth: auth);
      final fr = lookupAppLocalizations(const Locale('fr'));
      await tester.tap(find.text(fr.feedForYou));
      await settle(tester);
      expect(server.recommendCalls.single['lang'], 'fr');
      await close(tester);
    });
  });

  group('device language', () {
    for (final (device, expected) in [
      (const Locale('pt', 'PT'), 'pt'),
      (
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
        'zh',
      ),
      (const Locale('ar', 'SA'), 'ar'),
      (const Locale('ru', 'RU'), 'en'),
    ]) {
      testWidgets('$device -> $expected', (tester) async {
        tester.platformDispatcher.localesTestValue = [device];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        final content = RecordingApi();
        await openApp(
          tester,
          language: LanguageController(),
          content: content,
          auth: auth,
        );
        final l = lookupAppLocalizations(Locale(expected));
        expect(find.text(l.feedHot), findsOneWidget);
        expect(content.uris.first.queryParameters['lang'], expected);
        expect(
          Directionality.of(tester.element(find.byType(FeedScreen))),
          expected == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await close(tester);
      });
    }
  });

  testWidgets('interests stored in another language are asked for again', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'interests': jsonEncode([
        {'slug': 'dentistry', 'title': 'Dentistry', 'lang': 'en'},
      ]),
      'interests_welcomed': ['dentistry'],
    });
    final content = RecordingApi();
    await openApp(
      tester,
      language: LanguageController()..value = 'it',
      content: content,
      auth: auth,
    );
    final asked = content.uris.where(
      (u) => u.path.endsWith('/interest/dentistry'),
    );
    expect(asked, isNotEmpty);
    expect(asked.first.queryParameters['lang'], 'it');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('interests'), contains('"lang":"it"'));
    await close(tester);
  });
}
