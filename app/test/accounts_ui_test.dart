import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/accounts/account_sheet.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/player/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('signed out: feed and player work, no For you tab', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    expect(auth.signedIn, isFalse);
    expect(find.text('Hot'), findsOneWidget);
    expect(find.text('For you'), findsNothing);
    expect(find.byTooltip('You (sign in)'), findsOneWidget);
    expect(find.byTooltip('Like (sign in)'), findsOneWidget);
    expect(server.calls, isEmpty); // nothing needed an account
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
    expect(find.text('For you'), findsOneWidget);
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

  testWidgets('heart: signed out opens sign-in, signed in likes and unlikes', (
    tester,
  ) async {
    await openFeed(tester, auth: auth);
    await tester.tap(find.byTooltip('Like (sign in)'));
    await settle(tester);
    expect(find.text('Sign in to PaperReels'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    await auth.verifyEmailCode('me@example.com', '123456');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Like'));
    await tester.pump();
    // optimistic: the filled heart and the "Unlike" label are there at once
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byTooltip('Unlike'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(server.likes, hasLength(1));
    await tester.tap(find.byTooltip('Unlike'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(server.likes, isEmpty);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    await closeFeed(tester);
  });

  testWidgets('sign out removes the For you tab', (tester) async {
    await openFeed(tester, auth: auth);
    await signInByEmail(tester);
    await tester.tap(find.byTooltip('You, signed in as Me Tester'));
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(auth.signedIn, isFalse);
    expect(find.text('For you'), findsNothing);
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
    expect(find.text('For you'), findsNothing);
    await closeFeed(tester);
  });

  testWidgets('the sheet widget alone has labelled controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AccountSheet(auth: auth)),
      ),
    );
    expect(find.byTooltip('Continue with email'), findsOneWidget);
    expect(find.bySemanticsLabel('Continue with email'), findsOneWidget);
  });
}
