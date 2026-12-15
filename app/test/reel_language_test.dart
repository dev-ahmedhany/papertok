import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/feed/saved_store.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/player/reel_keyboard.dart';
import 'package:papertok/player/reel_player.dart';
import 'package:papertok/player/voice.dart';
import 'package:papertok/scenes/hook_scene.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/feed_ui.dart';

/// The reel's language vs the UI language: the "EN" badge, scenes drawn in the reel's language,
/// and the tap / arrow-key direction in Arabic.
final Map<String, dynamic> _first =
    ((jsonDecode(File('../fixtures/sample-feed.json').readAsStringSync())
                    as Map)['items']
                as List)
            .first
        as Map<String, dynamic>;

/// The fixture reel, said to be in [lang] (null: the field is missing, like an older server).
Reel reelIn(String? lang) => Reel.fromJson({..._first, 'lang': lang});

Future<void> pumpReel(
  WidgetTester tester, {
  required String ui,
  required Reel reel,
  ReelController? controller,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = controller ?? ReelController();
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(ui),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: ReelKeyboard(
          controller: ctl,
          child: ReelPlayer(
            reel: reel,
            active: true,
            saved: SavedStore(),
            controller: ctl,
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

Finder sceneLabel(AppLocalizations l, int i, int n) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == l.sceneOf(i, n),
);

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Voice.instance.enabled.value = false;
  });

  final badge = find.byKey(const ValueKey('reel-en-badge'));

  group('"EN" badge', () {
    testWidgets('an English reel in the English UI: no badge', (tester) async {
      await pumpReel(tester, ui: 'en', reel: reelIn('en'));
      expect(badge, findsNothing);
      await close(tester);
    });

    for (final ui in ['ar', 'es', 'ja']) {
      testWidgets('an English reel in the $ui UI: "EN", said in $ui', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpReel(tester, ui: ui, reel: reelIn('en'));
        expect(badge, findsOneWidget);
        expect(
          find.descendant(of: badge, matching: find.text('EN')),
          findsOneWidget,
        );
        final l = lookupAppLocalizations(Locale(ui));
        expect(find.bySemanticsLabel(l.reelInEnglish), findsOneWidget);
        expect(find.byTooltip(l.reelInEnglish), findsOneWidget);
        semantics.dispose();
        await close(tester);
      });
    }

    testWidgets('a translated reel in its own UI language: no badge', (
      tester,
    ) async {
      await pumpReel(tester, ui: 'ar', reel: reelIn('ar'));
      expect(badge, findsNothing);
      await pumpReel(tester, ui: 'de', reel: reelIn('de'));
      expect(badge, findsNothing);
      await close(tester);
    });

    testWidgets('a reel without "lang" (an older server) counts as English', (
      tester,
    ) async {
      expect(reelIn(null).lang, 'en');
      await pumpReel(tester, ui: 'hi', reel: reelIn(null));
      expect(badge, findsOneWidget);
      await close(tester);
    });

    testWidgets('the badge stays on the smallest phone with big text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpReel(tester, ui: 'de', reel: reelIn('en'), width: 280);
      expect(tester.takeException(), isNull);
      expect(badge, findsOneWidget);
      await close(tester);
    });
  });

  group('a scene is drawn in the reel\'s language', () {
    testWidgets(
      'English reel, Arabic UI: the scene is English and left to right, '
      'the controls Arabic and right to left',
      (tester) async {
        await pumpReel(tester, ui: 'ar', reel: reelIn('en'));
        final scene = tester.element(find.byType(HookScene));
        expect(Directionality.of(scene), TextDirection.ltr);
        expect(Localizations.localeOf(scene), const Locale('en'));
        final ar = lookupAppLocalizations(const Locale('ar'));
        final save = tester.element(find.byTooltip(ar.save));
        expect(Directionality.of(save), TextDirection.rtl);
        await close(tester);
      },
    );

    testWidgets('Arabic reel, Arabic UI: the scene is right to left', (
      tester,
    ) async {
      await pumpReel(tester, ui: 'ar', reel: reelIn('ar'));
      final scene = tester.element(find.byType(HookScene));
      expect(Directionality.of(scene), TextDirection.rtl);
      expect(Localizations.localeOf(scene), const Locale('ar'));
      await close(tester);
    });
  });

  group('right to left: "next" is on the left', () {
    // Swipe sideways = next / previous scene (a tap pauses, like TikTok).
    Future<void> swipe(WidgetTester tester, double dx) async {
      await tester.flingFrom(const Offset(195, 300), Offset(dx, 0), 1200);
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('Arabic: a swipe to the right goes forward, to the left back', (
      tester,
    ) async {
      final l = lookupAppLocalizations(const Locale('ar'));
      final n = reelIn('ar').scenes.length;
      await pumpReel(tester, ui: 'ar', reel: reelIn('ar'));
      expect(sceneLabel(l, 1, n), findsWidgets);
      await swipe(tester, 160);
      expect(sceneLabel(l, 2, n), findsWidgets);
      await swipe(tester, -160);
      expect(sceneLabel(l, 1, n), findsWidgets);
      await close(tester);
    });

    testWidgets(
      'English: a swipe to the left goes forward, to the right back',
      (tester) async {
        final l = lookupAppLocalizations(const Locale('en'));
        final n = reelIn('en').scenes.length;
        await pumpReel(tester, ui: 'en', reel: reelIn('en'));
        await swipe(tester, -160);
        expect(sceneLabel(l, 2, n), findsWidgets);
        await swipe(tester, 160);
        expect(sceneLabel(l, 1, n), findsWidgets);
        await close(tester);
      },
    );

    testWidgets('a tap pauses, a second tap plays (the scene stays)', (
      tester,
    ) async {
      final l = lookupAppLocalizations(const Locale('en'));
      final n = reelIn('en').scenes.length;
      await pumpReel(tester, ui: 'en', reel: reelIn('en'));
      await tester.tapAt(const Offset(195, 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pausedShown(tester), isTrue);
      expect(sceneLabel(l, 1, n), findsWidgets);
      // paused: the scene does not advance however long we wait
      await tester.pump(const Duration(seconds: 20));
      expect(sceneLabel(l, 1, n), findsWidgets);
      await tester.tapAt(const Offset(195, 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pausedShown(tester), isFalse);
      await close(tester);
    });

    testWidgets('Arabic: the left arrow key goes forward', (tester) async {
      final l = lookupAppLocalizations(const Locale('ar'));
      final n = reelIn('ar').scenes.length;
      await pumpReel(tester, ui: 'ar', reel: reelIn('ar'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(const Duration(milliseconds: 400));
      expect(sceneLabel(l, 2, n), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 400));
      expect(sceneLabel(l, 1, n), findsWidgets);
      await close(tester);
    });
  });
}
