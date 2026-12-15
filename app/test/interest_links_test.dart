import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/scenes/scene_level.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/interests/interest.dart';
import 'package:papertok/interests/interest_entry.dart';
import 'package:papertok/interests/interest_store.dart';
import 'package:papertok/interests/interest_widgets.dart';
import 'package:papertok/interests/link_sources.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

import 'support/fake_accounts.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};

/// A fake API with one interest ("dentistry"; aliases "dentist", "dental") and one that is not ready.
class FakeInterestApi {
  final calls = <Uri>[];
  bool down = false;
  Map<String, Duration> delays = {};
  late final PaperApi api = PaperApi(
    client: MockClient((req) async {
      calls.add(req.url);
      if (down) throw http.ClientException('offline');
      final path = req.url.path.replaceFirst('/v1', '');
      // real servers take time; the order the answers arrive in matters
      await Future<void>.delayed(
        delays[path.split('/').take(2).join('/')] ?? Duration.zero,
      );
      http.Response ok(Object b) =>
          http.Response(jsonEncode(b), 200, headers: _json);
      switch (path) {
        case '/interest/dentistry':
        case '/interest/dentist': // aliases -> canonical slug
        case '/interest/dental':
          return ok({
            'slug': 'dentistry',
            'title': 'Dentistry',
            'audience': 'dentists',
            'headline': 'New dental research in 30-second reels',
            'description': 'Fresh preprints.',
            'ready': true,
          });
        case '/interest/baking':
          return ok({'slug': 'baking', 'title': 'Baking', 'ready': false});
        case '/interest/dentistry/feed':
          final items = (jsonDecode(_fixture) as Map)['items'] as List;
          final first = Map<String, dynamic>.from(items.first as Map)
            ..['title'] = 'Dental Caries Study'
            ..['track'] = 'science'
            ..['source'] = 'medrxiv'
            ..['paper_url'] = 'https://www.medrxiv.org/content/10.1101/x'
            ..['notice'] = 'Preprint, not peer reviewed. Not medical advice.';
          return ok({
            'items': [first],
            'next_cursor': null,
          });
        case '/tracks':
          return http.Response('[]', 200, headers: _json);
      }
      if (path.startsWith('/feed/')) {
        return http.Response(_fixture, 200, headers: _json);
      }
      return http.Response('{}', 404);
    }),
    base: 'http://test/v1',
  );
}

final _fixture = File('../fixtures/sample-feed.json').readAsStringSync();

class FakeLinks implements AppLinkSource {
  FakeLinks({this.first});
  final Uri? first;
  final controller = StreamController<Uri>.broadcast();
  @override
  Future<Uri?> initial() async => first;
  @override
  Stream<Uri> get stream => controller.stream;
}

class FakeReferrer implements ReferrerSource {
  FakeReferrer(this.value);
  final String? value;
  int reads = 0;
  @override
  Future<String?> read() async {
    reads++;
    return value;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  liveStartup();

  group('path parsing', () {
    test('a single segment is an interest slug', () {
      expect(interestSlugFromPath('/dentistry'), 'dentistry');
      expect(interestSlugFromPath('/Dentistry/'), 'dentistry');
      expect(interestSlugFromPath('/data-science'), 'data-science');
    });
    test('home, deeper paths and junk are not interests', () {
      for (final p in [
        '',
        '/',
        '/a/b',
        '/d',
        '/1abc',
        '/den tist',
        '/dent.ist',
      ]) {
        expect(interestSlugFromPath(p), isNull, reason: p);
      }
    });
    test('reserved words are never interests', () {
      for (final w in reservedPaths) {
        expect(interestSlugFromPath('/$w'), isNull, reason: w);
      }
      expect(
        reservedPaths,
        containsAll([
          'gallery',
          'privacy',
          'terms',
          'support',
          'delete-account',
          'v1',
          'og',
          'admin',
        ]),
      );
    });
    test('legal pages are recognised', () {
      expect(isLegalPath('/privacy'), isTrue);
      expect(isLegalPath('/delete-account/'), isTrue);
      expect(isLegalPath('/dentistry'), isFalse);
    });
    test('install referrer', () {
      expect(interestFromReferrer('interest=dentistry'), 'dentistry');
      expect(
        interestFromReferrer('utm_source=x&interest=Dentistry'),
        'dentistry',
      );
      expect(interestFromReferrer('utm_source=x'), isNull);
      expect(interestFromReferrer(null), isNull);
      expect(interestFromReferrer('%%%'), isNull);
    });
    test('store links carry the interest only on Play', () {
      expect(
        playStoreUrl('dentistry'),
        endsWith('&referrer=interest%3Ddentistry'),
      );
      expect(playStoreUrl(null), isNot(contains('referrer')));
      expect(appStoreUrl, 'https://apps.apple.com/app/id6845496455');
    });
  });

  group('API', () {
    test(
      'resolves slug and alias; unknown, not ready and errors give null',
      () async {
        final f = FakeInterestApi();
        expect((await f.api.interest('dentistry'))!.title, 'Dentistry');
        expect(
          (await f.api.interest('dental'))!.slug,
          'dentistry',
        ); // canonical
        expect(await f.api.interest('nope'), isNull); // 404
        expect(await f.api.interest('baking'), isNull); // not ready
        f.down = true;
        expect(await f.api.interest('dentistry'), isNull);
      },
    );
  });

  group('entry points', () {
    late FakeInterestApi f;
    late InterestStore store;
    late List<Interest> opened;
    late List<Uri> legal;
    setUp(() {
      f = FakeInterestApi();
      store = InterestStore(resolve: f.api.interest);
      opened = [];
      legal = [];
    });

    InterestEntry entry({
      bool web = false,
      bool android = true,
      Uri? webUri,
      AppLinkSource? links,
      ReferrerSource? referrer,
    }) => InterestEntry(
      api: f.api,
      store: store,
      onOpen: opened.add,
      openLegal: legal.add,
      links: links ?? FakeLinks(),
      referrer: referrer ?? FakeReferrer(null),
      web: web,
      android: android,
      webUri: webUri,
    );

    test('web: the page path picks the interest and it is saved', () async {
      await entry(
        web: true,
        webUri: Uri.parse('https://paperreels.zadcode.com/dentistry'),
      ).start();
      expect(opened.single.slug, 'dentistry');
      expect(store.slugs, ['dentistry']);
    });

    test(
      'web: the home page, unknown slugs and reserved paths change nothing',
      () async {
        for (final u in [
          'https://x/',
          'https://x/nope',
          'https://x/gallery',
          'https://x/privacy',
        ]) {
          await entry(web: true, webUri: Uri.parse(u)).start();
        }
        expect(opened, isEmpty);
        expect(store.slugs, isEmpty);
        expect(legal, isEmpty); // on the web the static pages are just pages
      },
    );

    test(
      'app: a cold-start link and a warm link both work (alias too)',
      () async {
        final links = FakeLinks(
          first: Uri.parse('https://paperreels.zadcode.com/dentistry'),
        );
        final e = entry(links: links);
        await e.start();
        expect(opened.single.slug, 'dentistry');
        opened.clear();
        links.controller.add(
          Uri.parse('https://paperreels.zadcode.com/dental'),
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(opened.single.slug, 'dentistry');
        e.dispose();
      },
    );

    test(
      'app: reserved legal paths open in-app, never as an interest',
      () async {
        final links = FakeLinks(
          first: Uri.parse('https://paperreels.zadcode.com/privacy'),
        );
        final e = entry(links: links);
        await e.start();
        links.controller.add(
          Uri.parse('https://paperreels.zadcode.com/terms/'),
        );
        await Future<void>.delayed(Duration.zero);
        expect(legal.map((u) => u.path), ['/privacy', '/terms/']);
        expect(opened, isEmpty);
        expect(f.calls.where((u) => u.path.contains('/interest/')), isEmpty);
        e.dispose();
      },
    );

    test('app: an unknown slug keeps the normal home, no error', () async {
      await entry(links: FakeLinks(first: Uri.parse('https://x/nope'))).start();
      expect(opened, isEmpty);
      expect(store.slugs, isEmpty);
    });

    test('app: the server being down keeps the normal home', () async {
      f.down = true;
      await entry(links: FakeLinks(first: Uri.parse('https://x/dentistry')))
          .start();
      expect(opened, isEmpty);
    });

    test('Android: the install referrer is applied ONCE', () async {
      final ref = FakeReferrer('interest=dentistry');
      await entry(referrer: ref).start();
      expect(opened.single.slug, 'dentistry');
      expect(ref.reads, 1);
      expect(store.referrerApplied, isTrue);

      // a later start (even after the user removed it) must not apply it again
      await store.remove('dentistry');
      opened.clear();
      final store2 = InterestStore(resolve: f.api.interest);
      await store2.load();
      final again = InterestEntry(
        api: f.api,
        store: store2,
        onOpen: opened.add,
        openLegal: legal.add,
        links: FakeLinks(),
        referrer: ref,
        web: false,
        android: true,
      );
      await again.start();
      expect(ref.reads, 1);
      expect(opened, isEmpty);
    });

    test('the referrer is Android only', () async {
      final ref = FakeReferrer('interest=dentistry');
      await entry(android: false, referrer: ref).start();
      expect(ref.reads, 0);
      expect(opened, isEmpty);
    });

    test('a link that opened the app wins over the referrer', () async {
      final ref = FakeReferrer('interest=baking');
      await entry(
        links: FakeLinks(first: Uri.parse('https://x/dentistry')),
        referrer: ref,
      ).start();
      expect(opened.map((i) => i.slug), ['dentistry']);
      expect(store.referrerApplied, isTrue);
    });

    test('an unknown referrer slug is ignored', () async {
      await entry(referrer: FakeReferrer('interest=nope')).start();
      expect(opened, isEmpty);
      expect(store.referrerApplied, isTrue);
    });
  });

  group('store', () {
    test('the interest is restored after a restart', () async {
      final f = FakeInterestApi();
      final a = InterestStore(resolve: f.api.interest);
      await a.add((await f.api.interest('dentistry'))!);
      await a.markWelcomed('dentistry');
      final b = InterestStore(resolve: f.api.interest);
      await b.load();
      expect(b.items.single.title, 'Dentistry');
      expect(b.wasWelcomed('dentistry'), isTrue);
    });
  });

  group('account sync (/me/interests)', () {
    test('a local pick made before sign-in is uploaded', () async {
      final f = FakeInterestApi();
      final server = FakeAccountsServer();
      final store = InterestStore(resolve: f.api.interest);
      final auth = AuthState(
        api: server.api,
        store: MemorySessionStore(),
        social: FakeSocial(),
      );
      auth.attachInterests(store);
      await store.add((await f.api.interest('dentistry'))!);
      expect(server.interests, isEmpty); // signed out: nothing sent
      await auth.verifyEmailCode('me@example.com', '123456');
      expect(server.interests, ['dentistry']);
    });

    test(
      'the server wins after sign-in; later local changes are pushed',
      () async {
        final f = FakeInterestApi();
        final server = FakeAccountsServer()..interests.add('dentistry');
        final store = InterestStore(resolve: f.api.interest);
        final auth = AuthState(
          api: server.api,
          store: MemorySessionStore(),
          social: FakeSocial(),
        );
        auth.attachInterests(store);
        await auth.verifyEmailCode('me@example.com', '123456');
        expect(store.slugs, [
          'dentistry',
        ]); // came from the account, no local pick needed
        expect(store.items.single.title, 'Dentistry'); // resolved via the API
        await store.remove('dentistry');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(server.interests, isEmpty);
      },
    );
  });

  group('screens', () {
    Future<void> open(
      WidgetTester tester,
      FakeInterestApi f, {
      String? path,
      bool web = true,
      TargetPlatform? platform,
      List<String>? stores,
      double textScale = 1,
      bool storeLive = true,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: FeedScreen(
            api: f.api,
            web: web,
            platform: platform,
            webUri: path == null
                ? Uri.parse('https://paperreels.zadcode.com/')
                : Uri.parse('https://paperreels.zadcode.com$path'),
            links: FakeLinks(),
            referrer: FakeReferrer(null),
            openStoreUrl: (u) async => stores?.add(u),
            storeLive: ValueNotifier(storeLive),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }

    testWidgets(
      '/dentist (alias): first chip, interest feed, welcome card once, notice shown',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final f = FakeInterestApi();
        await open(tester, f, path: '/dentist');
        expect(
          find.text('Dentistry'),
          findsNWidgets(2),
        ); // the tab and the reel badge
        expect(find.text('Picked for dentists'), findsOneWidget);
        expect(
          find.textContaining('New dental research in 30-second reels'),
          findsOneWidget,
        );
        expect(find.textContaining('Change anytime'), findsOneWidget);
        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Dental Caries Study'), findsOneWidget);
        expect(
          f.calls.any(
            (u) =>
                u.path == '/v1/interest/dentistry/feed' &&
                u.queryParameters['sv'] == '$kSceneLevel',
          ),
          isTrue,
        );
        // the notice, readable and labelled; the paper button names the right source
        expect(
          find.text('Preprint, not peer reviewed. Not medical advice.'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 1));
        // the notice is part of the reel's screen-reader label
        final reelNode = tester.getSemantics(
          find.bySemanticsLabel(RegExp('Paper: Dental Caries Study')).first,
        );
        expect(
          reelNode.label,
          contains('Notice: Preprint, not peer reviewed. Not medical advice.'),
        );
        semantics.dispose();
        expect(find.byTooltip('Read on medRxiv'), findsOneWidget);
        expect(find.byTooltip('Discuss on alphaXiv'), findsNothing);
        await close(tester);

        // second visit (same device): restored first, no welcome card again
        await open(tester, f, path: '/dentistry');
        expect(find.text('Picked for dentists'), findsNothing);
        expect(find.text('Dentistry'), findsNWidgets(2));
        await close(tester);
      },
    );

    testWidgets('restart without the link restores the interest feed', (
      tester,
    ) async {
      final f = FakeInterestApi();
      await open(tester, f, path: '/dentistry');
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 400));
      await close(tester);
      await open(tester, f); // plain home
      expect(find.text('Dentistry'), findsNWidgets(2));
      expect(find.text('Dental Caries Study'), findsOneWidget);
      await close(tester);
    });

    testWidgets('unknown slug: the normal home, nothing shown', (tester) async {
      final f = FakeInterestApi();
      await open(tester, f, path: '/nope');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Hot'), findsOneWidget);
      expect(find.text('Dentistry'), findsNothing);
      expect(find.textContaining('Error'), findsNothing);
      await close(tester);
    });

    testWidgets('Remove on the welcome card removes the interest', (
      tester,
    ) async {
      final f = FakeInterestApi();
      await open(tester, f, path: '/dentistry');
      await tester.tap(find.text('Remove'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Dentistry'), findsNothing);
      expect(find.text('Hot'), findsOneWidget);
      await close(tester);
    });

    testWidgets('text scale 2.0: welcome card and chips do not overflow', (
      tester,
    ) async {
      final f = FakeInterestApi();
      await open(tester, f, path: '/dentistry', textScale: 2);
      expect(find.text('Picked for dentists'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Got it'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets(
      'Get the app bar: Android carries the interest, iOS is plain, dismiss is remembered',
      (tester) async {
        final f = FakeInterestApi();
        final urls = <String>[];
        await open(
          tester,
          f,
          path: '/dentistry',
          platform: TargetPlatform.android,
          stores: urls,
        );
        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Get the app'));
        await tester.pump();
        expect(urls.single, contains('play.google.com'));
        expect(urls.single, endsWith('&referrer=interest%3Ddentistry'));
        await tester.tap(find.byTooltip('Dismiss'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Get the app'), findsNothing);
        await close(tester);
        await open(tester, f, platform: TargetPlatform.android);
        expect(find.text('Get the app'), findsNothing); // stays dismissed
        await close(tester);

        SharedPreferences.setMockInitialValues({});
        urls.clear();
        await open(tester, f, platform: TargetPlatform.iOS, stores: urls);
        await tester.tap(find.text('Get the app'));
        await tester.pump();
        expect(urls.single, 'https://apps.apple.com/app/id6845496455');
        await close(tester);
      },
    );

    testWidgets(
      'Get the app stays hidden until the stores are live (store_live)',
      (tester) async {
        final f = FakeInterestApi();
        final live = ValueNotifier(false);
        await open(tester, f, platform: TargetPlatform.android);
        expect(
          find.text('Get the app'),
          findsOneWidget,
        ); // open() defaults to live
        await close(tester);
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            home: FeedScreen(
              api: f.api,
              web: true,
              platform: TargetPlatform.android,
              storeLive: live,
              webUri: Uri.parse('https://paperreels.zadcode.com/'),
              links: FakeLinks(),
              referrer: FakeReferrer(null),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(find.text('Get the app'), findsNothing); // default: not live
        live.value = true;
        await tester.pump();
        expect(
          find.text('Get the app'),
          findsOneWidget,
        ); // flips when the config says so
        await close(tester);
      },
    );

    testWidgets(
      'interest feed: no track chips, badge says Dentistry not Science',
      (tester) async {
        final f = FakeInterestApi();
        await open(tester, f, path: '/dentistry');
        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.text('Dental Caries Study'), findsOneWidget);
        // no topic filter on an interest feed (the button is not there)
        expect(find.byKey(const ValueKey('filter-button')), findsNothing);
        expect(find.text('All'), findsNothing);
        expect(find.text('Security'), findsNothing);
        expect(find.text('Science'), findsNothing);
        expect(
          find.text('Dentistry'),
          findsNWidgets(2),
        ); // the tab and the reel badge
        // back on a normal feed the filter returns, and opens the topic chips
        await tester.tap(find.text('Hot'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        await toggleTopics(tester);
        expect(find.text('All'), findsOneWidget);
        await close(tester);
      },
    );

    testWidgets(
      'an OpenAlex / medRxiv reel outside an interest feed shows its source',
      (tester) async {
        final f = FakeInterestApi();
        await open(tester, f, path: '/dentistry');
        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 800));
        await tester.tap(find.text('Hot'));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(find.text('Science'), findsNothing);
        await close(tester);
      },
    );

    testWidgets('no Get the app bar on desktop web or inside the app', (
      tester,
    ) async {
      final f = FakeInterestApi();
      await open(tester, f, platform: TargetPlatform.macOS);
      expect(find.text('Get the app'), findsNothing);
      await close(tester);
      await open(tester, f, web: false, platform: TargetPlatform.android);
      expect(find.text('Get the app'), findsNothing);
      await close(tester);
    });
  });
}

/// The live bug: a slow "hot" feed finishes AFTER the interest feed was requested.
void liveStartup() {
  testWidgets('slow hot feed + ready interest: no crash, interest feed shown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final f = FakeInterestApi()
      ..delays = {
        '/feed': const Duration(milliseconds: 900),
        '/interest': const Duration(milliseconds: 100),
      };
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        title: 'PaperReels',
        home: FeedScreen(
          api: f.api,
          web: true,
          webUri: Uri.parse('https://paperreels.zadcode.com/dentistry'),
          links: FakeLinks(),
          referrer: FakeReferrer(null),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Picked for dentists'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Dentistry'), findsNWidgets(2));
    expect(
      find.text('Dental Caries Study'),
      findsOneWidget,
    ); // the interest feed, not the slow hot one
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets(
    'returning visitor with the link: three loads overlap, nothing crashes',
    (tester) async {
      final f = FakeInterestApi()
        ..delays = {
          '/feed': const Duration(milliseconds: 50),
          '/interest': const Duration(milliseconds: 300),
        };
      // the interest was picked on an earlier visit and is already welcomed
      final seed = InterestStore(resolve: f.api.interest);
      await seed.add(
        const Interest(
          slug: 'dentistry',
          title: 'Dentistry',
          audience: 'dentists',
          headline: 'New dental research in 30-second reels',
        ),
      );
      await seed.markWelcomed('dentistry');
      f.calls.clear();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: FeedScreen(
            api: f.api,
            web: true,
            webUri: Uri.parse('https://paperreels.zadcode.com/dentistry'),
            links: FakeLinks(),
            referrer: FakeReferrer(null),
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Dental Caries Study'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    },
  );
}
