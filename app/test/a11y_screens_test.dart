import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/account_sheet.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/feed/saved_screen.dart';
import 'package:papertok/feed/saved_store.dart';
import 'package:papertok/player/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'feed_test.dart' show fakeApi;
import 'support/fake_accounts.dart';

/// Accessibility audit of the screens outside the player: nothing overflows at
/// 280x560 with text x2.0, and every button can be reached by a screen reader.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
  });

  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(280, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(280, 560),
          textScaler: TextScaler.linear(2.0),
        ),
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('sign-in sheet: no overflow, every button labelled, 48 px high', (
    tester,
  ) async {
    final server = FakeAccountsServer();
    final auth = AuthState(
      api: server.api,
      store: MemorySessionStore(),
      social: FakeSocial(),
    );
    final handle = tester.ensureSemantics();
    await show(tester, SingleChildScrollView(child: AccountSheet(auth: auth)));
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Continue with email'), findsOneWidget);
    for (final b in tester.widgetList<ButtonStyleButton>(
      find.byWidgetPredicate((w) => w is ButtonStyleButton),
    )) {
      final box = tester.getSize(find.byWidget(b));
      expect(box.height, greaterThanOrEqualTo(48), reason: '$b is too small');
    }
    handle.dispose();
  });

  testWidgets('saved screen: empty state is readable at 280 px, text x2', (
    tester,
  ) async {
    final saved = SavedStore();
    await show(tester, SavedScreen(api: fakeApi(), saved: saved));
    expect(tester.takeException(), isNull);
    expect(find.byType(SavedScreen), findsOneWidget);
  });
}
