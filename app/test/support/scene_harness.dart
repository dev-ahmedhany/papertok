import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/scenes/scene_view.dart';

/// Pumps any scene type the way the player shows it and checks the rules every scene must follow:
/// 360x640 phone (plus 280x560 at text scale 2.0), text scale 1.0 and 2.0, with and without reduced motion, no overflow,
/// and a Semantics label. The scene families reuse this in their own tests:
///
///     SceneHarness.run('bar_chart');   // inside main()
///
/// Samples come from `catalog/samples/<type>.json` (repo root; `<type>.max.json` is the
/// longest-text variant). Until the catalog exists, `test/support/samples/` has the core ones.
/// UI languages every scene family is also checked in (280x560, text x2.0): right-to-left Arabic,
/// long German words, tall Devanagari, and Japanese.
const sceneTestLocales = ['ar', 'de', 'hi', 'ja'];

class SceneHarness {
  static const sampleDirs = ['../catalog/samples', 'test/support/samples'];

  /// The sample files for [type]: `<type>.json` from the first folder that has it, plus any
  /// `<type>.max.json` (longest-text variant) from any folder.
  static List<Map<String, dynamic>> samples(String type) {
    Map<String, dynamic> read(File f) =>
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    File? find(String name) {
      for (final dir in sampleDirs) {
        final f = File('$dir/$name');
        if (f.existsSync()) return f;
      }
      return null;
    }

    final base = find('$type.json');
    if (base == null) {
      throw StateError('No sample for scene type "$type" in $sampleDirs');
    }
    final max = find('$type.max.json');
    return [read(base), if (max != null) read(max)];
  }

  /// Registers the tests for one scene type. [locales]: the UI languages to check at the smallest
  /// size too (the scene's own labels are translated and Arabic is right-to-left).
  static void run(String type, {List<String> locales = const []}) {
    final all = samples(type);
    for (final code in locales) {
      testWidgets(
        '$type (max sample, $code): 280x560, text x2.0',
        (tester) => check(
          tester,
          all.last,
          textScale: 2.0,
          reduceMotion: false,
          size: const Size(280, 560),
          locale: Locale(code),
        ),
      );
    }
    for (var n = 0; n < all.length; n++) {
      final sample = all[n];
      final variant = n == 0 ? 'sample' : 'max sample';
      for (final scale in [1.0, 2.0]) {
        for (final reduce in [false, true]) {
          testWidgets(
            '$type ($variant): text x$scale, ${reduce ? 'reduced' : 'full'} motion',
            (tester) =>
                check(tester, sample, textScale: scale, reduceMotion: reduce),
          );
        }
      }
      // Smallest supported screen: Android largest display size + largest font.
      testWidgets(
        '$type ($variant): 280x560, text x2.0',
        (tester) => check(
          tester,
          sample,
          textScale: 2.0,
          reduceMotion: false,
          size: const Size(280, 560),
        ),
      );
    }
  }

  static Future<void> check(
    WidgetTester tester,
    Map<String, dynamic> sample, {
    required double textScale,
    required bool reduceMotion,
    Size size = const Size(360, 640),
    Locale? locale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final scene = Scene.fromJson(sample);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: [for (final c in appLanguages.keys) Locale(c)],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Builder(builder: (_) => buildScene(scene, Colors.purple)),
        ),
      ),
    );
    // Scenes animate in (and some loop forever): pump the whole intro, not pumpAndSettle.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    // Overflow errors are reported as exceptions by the framework.
    expect(
      tester.takeException(),
      isNull,
      reason: '${scene.type} overflowed or threw (${locale ?? 'en'})',
    );
    final labelled = find.byWidgetPredicate(
      (w) => w is Semantics && (w.properties.label ?? '').trim().isNotEmpty,
    );
    expect(
      labelled,
      findsWidgets,
      reason: '${scene.type} has no Semantics label',
    );
  }
}
