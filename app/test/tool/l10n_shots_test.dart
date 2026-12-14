// Screenshots of the app's own screens in every UI language, with real fonts (the bundled Latin
// fonts and the machine's Noto script fonts): to check by eye that no language shows tofu boxes,
// cut words or a wrong direction.
//
//   L10N_SHOTS=~/coord/wave9-shots flutter test test/tool/l10n_shots_test.dart
//   L10N_SHOTS_LANGS=ar,hi to draw only some languages.
//
// Without L10N_SHOTS this file does nothing, so the normal test run skips it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/accounts/auth_state.dart';
import 'package:papertok/accounts/session_store.dart';
import 'package:papertok/feed/feed_screen.dart';
import 'package:papertok/interests/interest.dart';
import 'package:papertok/interests/interest_widgets.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/main.dart';
import 'package:papertok/player/voice.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lang_test.dart' show RecordingApi, quietFeed;
import '../support/fake_accounts.dart';

final _out = Platform.environment['L10N_SHOTS'];

void main() {
  final out = _out;
  if (out == null) return;
  final langs =
      Platform.environment['L10N_SHOTS_LANGS']?.split(',') ??
      appLanguages.keys.toList();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
  });

  for (final code in langs) {
    for (final (w, h, scale) in [(390.0, 844.0, 1.0), (280.0, 560.0, 2.0)]) {
      testWidgets('$code ${w.toInt()}x${h.toInt()} x$scale', (tester) async {
        Directory(out).createSync(recursive: true);
        final l = lookupAppLocalizations(Locale(code));
        tester.view.physicalSize = Size(w, h);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final key = GlobalKey();
        final server = FakeAccountsServer();
        final auth = AuthState(
          api: server.api,
          store: MemorySessionStore(),
          social: FakeSocial(),
        );
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: PaperTokApp(
              language: LanguageController()..value = code,
              home: quietFeed(RecordingApi().api, auth: auth),
            ),
          ),
        );
        Future<void> frames([int n = 8]) async {
          for (var i = 0; i < n; i++) {
            await tester.pump(const Duration(milliseconds: 250));
          }
        }

        Future<void> shot(String name) async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$out/$code-${w.toInt()}x${h.toInt()}-$name.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          });
        }

        await frames();
        await shot('1-feed');
        await tester.tap(find.byTooltip(l.youSignIn));
        await frames();
        await shot('2-you');
        await tester.ensureVisible(find.byKey(const ValueKey('language-row')));
        await frames(2);
        await tester.tap(find.byKey(const ValueKey('language-row')));
        await frames();
        await shot('3-languages');
        Navigator.of(tester.element(find.byKey(const ValueKey('language-en'))))
            .pop();
        await frames(2);
        Navigator.of(tester.element(find.byKey(const ValueKey('language-row'))))
            .pop();
        await frames(4);
        showInterestWelcome(
          tester.element(find.byType(FeedScreen)),
          const Interest(
            slug: 'dentistry',
            title: 'Dentistry',
            audience: 'dentists',
            headline: 'New dental research in 30-second reels',
          ),
        );
        await frames();
        await shot('4-welcome');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    }
  }
}
