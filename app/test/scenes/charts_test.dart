import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/l10n/app_localizations_en.dart';
import 'package:papertok/scenes/charts/charts_common.dart';
import 'package:papertok/scenes/families/charts.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

/// Every chart through the shared harness (360x640, text x1 / x2, reduced motion), plus: it is
/// registered, and its screen-reader label carries the caption AND the numbers.
void main() {
  for (final type in chartsScenes.keys) {
    group(type, () {
      SceneHarness.run(type, locales: sceneTestLocales);

      testWidgets('is registered and reads its caption and numbers', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final scene = Scene.fromJson(SceneHarness.samples(type).first);
        expect(sceneRegistry.containsKey(type), isTrue);
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: buildScene(scene, Colors.purple))),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(scene.str('caption')))),
          findsWidgets,
        );
        // the label also holds at least one digit from the data (a chart reads its numbers)
        final label = tester
            .getSemantics(
              find
                  .bySemanticsLabel(RegExp(RegExp.escape(scene.str('caption'))))
                  .first,
            )
            .label;
        expect(
          RegExp(r'\d').hasMatch(label.replaceAll(scene.str('caption'), '')),
          isTrue,
          reason: '$type label has no numbers: $label',
        );
        semantics.dispose();
      });

      testWidgets('fits a 900 px wide web column', (tester) async {
        tester.view.physicalSize = const Size(900, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final scene = Scene.fromJson(SceneHarness.samples(type).first);
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: buildScene(scene, Colors.teal))),
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      });
    });
  }

  // numbers stay as written in every language: a signed one keeps its sign on its left even inside
  // right-to-left text (an invisible left-to-right isolate around it)
  test('signed numbers are isolated, plain ones are untouched', () {
    expect(fmt(1234.5), '1,234.5');
    expect(fmt(-3), '\u2066-3\u2069');
    expect(fmtRaw(-3), '-3');
    expect(valueText(-5, '%'), '\u2066-5%\u2069');
    expect(valueText(98.5, '%'), '98.5%');
    expect(keepLtr('+5'), '\u2066+5\u2069');
    expect(keepLtr('12 days'), '12 days');
    expect(abbr(-2500000), '\u2066-2.5M\u2069');
  });

  test('a painted label takes the direction of its own words', () {
    expect(textDirectionOf('Accuracy'), TextDirection.ltr);
    expect(textDirectionOf('الدقة'), TextDirection.rtl);
    expect(textDirectionOf('-3.2'), TextDirection.ltr);
  });

  test('direction words come from the strings', () {
    final l = AppLocalizationsEn();
    expect(directionWord(l, 'up'), 'up');
    expect(directionWord(l, 'down'), 'down');
    expect(directionWord(l, 'flat'), 'unchanged');
  });

  // the one text rule on a canvas: never split a word, shrink to the 12 px floor, then ellipsize
  test('FitLabel never breaks a word and never goes below 12 px', () {
    const style = TextStyle(fontSize: 20);
    final unit = FitLabel(
      '9 min',
      style,
      40,
      TextScaler.noScaling,
      maxLines: 2,
    );
    expect(
      unit.tp.computeLineMetrics().length,
      1,
      reason: '"9 min" stays together',
    );
    final long = FitLabel(
      'Overfitting',
      style,
      30,
      TextScaler.noScaling,
      maxLines: 3,
    );
    expect(long.k * 20, greaterThanOrEqualTo(12 - 1e-9));
    expect(
      long.tp.computeLineMetrics().length,
      1,
      reason: 'a word that cannot fit is cut, not split',
    );
  });
}
