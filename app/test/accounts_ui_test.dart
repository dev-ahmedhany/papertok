import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/accounts/account_sheet.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/player/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

import 'feed_test.dart' show openFeed, closeFeed;
import 'support/fake_accounts.dart';

/// The reel keeps animating, so pumpAndSettle would never finish: pump a few frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  late FakeAccountsServer server;
  late AuthState auth;
  late MemorySessionStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
    server = FakeAccountsServer();
    store = MemorySessionStore();
    auth = AuthState(api: server.api, store: store, social: FakeSocial());
  });

  Future<void> signInByEmail(WidgetTester tester) async {
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    await tester.tap(find.text('Continue with email'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'me@example.com');
    await tester.tap(find.text('Send me a code'));
    await settle(tester);
    expect(
      find.textContaining('6-digit code to me@example.com'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verify and sign in'));
    await settle(tester);
  }

  testWidgets('signed out: feed, player, likes and For you work', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    expect(auth.signedIn, isFalse);
    expect(find.text('Hot'), findsOneWidget);
    expect(find.text('For you'), findsOneWidget);
    expect(find.byTooltip('You (sign in)'), findsOneWidget);
    expect(find.byTooltip('Like'), findsOneWidget);
    expect(server.calls, isEmpty); // nothing needed an account
    await tester.tap(find.byTooltip('Like'));
    await settle(tester);
    expect(auth.likes, hasLength(1)); // liked signed out, no sheet
    expect(find.text('Sign in to PaperReels'), findsNothing);
    expect(server.calls, isEmpty);
    await tester.tap(find.text('For you'));
    await settle(tester);
    expect(server.calls, ['POST /recommend']);
    expect(server.recommendCalls.single['liked'], hasLength(1));
    await closeFeed(tester);
  });

  testWidgets('sign-in sheet offers only the configured methods', (
    tester,
  ) async {
    auth = AuthState(
      api: server.api,
      store: store,
      social: FakeSocial(googleOn: false),
    );
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    expect(find.text('Continue with email'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing); // no client id
    expect(find.text('Continue with Apple'), findsNothing); // not iOS
    expect(find.textContaining('Optional'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10)); // dismiss
    await settle(tester);
    await closeFeed(tester);
  });

  testWidgets('no working method: a calm note, no buttons, no error', (
    tester,
  ) async {
    server.providers = {'email': false, 'google': false, 'apple': false};
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    expect(
      find.textContaining(
        'Sign-in is being set up. Your likes and saved papers stay on this device for now.',
      ),
      findsOneWidget,
    );
    expect(find.text('Continue with email'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.textContaining('Error'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await closeFeed(tester);
  });

  testWidgets('a provider the server has not enabled is hidden', (
    tester,
  ) async {
    server.providers = {'email': true, 'google': false, 'apple': true};
    auth = AuthState(
      api: server.api,
      store: store,
      social: FakeSocial(appleOn: true),
    );
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing); // flag off
    expect(find.text('Continue with email'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await closeFeed(tester);
  });

  testWidgets(
    'the sheet is a centred column no wider than 480 on a desktop window',
    (tester) async {
      await openFeed(tester, auth: auth);
      tester.view.physicalSize = const Size(
        1440,
        900,
      ); // after openFeed (it sets a phone size)
      await tester.pump();
      await tester.tap(find.byTooltip('You (sign in)'));
      await settle(tester);
      final rect = tester.getRect(find.byType(AccountSheet));
      expect(
        rect.center.dx,
        closeTo(720, 2),
      ); // centred, not stretched to the left
      expect(
        tester.getSize(find.byType(AccountSheet)).width,
        lessThanOrEqualTo(480),
      );
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      await closeFeed(tester);
    },
  );

  testWidgets('Google and Apple buttons show when available', (tester) async {
    auth = AuthState(
      api: server.api,
      store: store,
      social: FakeSocial(appleOn: true),
    );
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await settle(tester);
    expect(auth.signedIn, isTrue);
    await closeFeed(tester);
  });

  testWidgets('email sign-in adds the For you tab and shows the account', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await signInByEmail(tester);
    expect(auth.signedIn, isTrue);
    expect(find.byTooltip('You, signed in as Me Tester'), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('a wrong code shows an error with an icon and text', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('You (sign in)'));
    await settle(tester);
    await tester.tap(find.text('Continue with email'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'me@example.com');
    await tester.tap(find.text('Send me a code'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('Verify and sign in'));
    await settle(tester);
    expect(
      find.textContaining('Error: That code is not right'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    expect(auth.signedIn, isFalse);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    await closeFeed(tester);
  });

  testWidgets('heart: works signed out; signing in uploads it once', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('Like'));
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byTooltip('Unlike'), findsOneWidget); // state in icon + label
    expect(server.likes, isEmpty); // nothing sent while signed out

    await auth.verifyEmailCode('me@example.com', '123456');
    await tester.pump(const Duration(milliseconds: 300));
    expect(server.likes, hasLength(1)); // uploaded at sign-in
    await tester.tap(find.byTooltip('Unlike'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(server.likes, isEmpty);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('sign out keeps the For you tab (it works signed out)', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await signInByEmail(tester);
    await tester.tap(find.byTooltip('You, signed in as Me Tester'));
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(auth.signedIn, isFalse);
    // The You tab stays open (signed out now); Home still has For you.
    expect(find.text('Sign in to PaperReels'), findsOneWidget);
    await goTab(tester, 0);
    expect(find.text('For you'), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('delete account needs two confirmations, then clears data', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await signInByEmail(tester);
    await tester.tap(find.byTooltip('You, signed in as Me Tester'));
    await settle(tester);
    await tester.tap(find.text('Delete account'));
    await settle(tester);
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Cancel')); // cancelling changes nothing
    await settle(tester);
    expect(server.deleted, isFalse);

    await tester.tap(find.text('Delete account'));
    await settle(tester);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('This cannot be undone'), findsOneWidget);
    expect(server.deleted, isFalse); // not yet
    await tester.tap(find.text('Delete forever'));
    await settle(tester);
    expect(server.deleted, isTrue);
    expect(auth.signedIn, isFalse);
    expect(await store.read(), isNull);
    expect(auth.likes, isEmpty);
    await closeFeed(tester);
  });

  testWidgets('the sheet widget alone has labelled controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AccountSheet(auth: auth)),
      ),
    );
    await settle(tester);
    expect(find.byTooltip('Continue with email'), findsOneWidget);
    expect(find.bySemanticsLabel('Continue with email'), findsOneWidget);
  });
}
