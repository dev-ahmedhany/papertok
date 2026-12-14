import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/l10n/l10n.dart';
import 'package:papertok/scenes/families/story.dart';
import 'package:papertok/scenes/scene_view.dart';

import '../support/scene_harness.dart';

Widget host(
  Map<String, dynamic> json, {
  bool reduce = false,
  double scale = 1,
  Locale? locale,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: [for (final c in appLanguages.keys) Locale(c)],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        disableAnimations: reduce,
      ),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (_) => buildScene(Scene.fromJson(json), Colors.purple),
      ),
    ),
  );
}

Map<String, dynamic> sample(String type) =>
    jsonDecode(File('../catalog/samples/$type.json').readAsStringSync())
        as Map<String, dynamic>;

/// The reveal texts are always laid out (so the scene does not jump); they fade in. True once faded in.
bool shown(WidgetTester t, String text) {
  final f = find.ancestor(
    of: find.text(text),
    matching: find.byType(AnimatedOpacity),
  );
  return f.evaluate().isNotEmpty &&
      t.widget<AnimatedOpacity>(f.first).opacity == 1;
}

Future<void> settle(WidgetTester t, [int ms = 6000]) async {
  for (var i = 0; i < ms ~/ 250; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  final types =
      (jsonDecode(
                File('../catalog/scenes/story.json').readAsStringSync(),
              )['scenes']
              as List)
          .map((s) => (s as Map)['type'] as String)
          .toList();

  test('every catalog story type has a builder and vice versa', () {
    expect(storyScenes.keys.toSet(), types.toSet());
  });

  for (final t in types) {
    group(t, () => SceneHarness.run(t, locales: sceneTestLocales));
  }

  // ---- behaviour ----
  testWidgets('quiz: a tap picks, shows the answer and a tick and cross', (
    t,
  ) async {
    await t.pumpWidget(host(sample('quiz')));
    await settle(t, 600);
    expect(shown(t, 'Correct'), isFalse);
    await t.tap(find.text('More GPUs'));
    await settle(t, 800);
    expect(shown(t, 'Not quite'), isTrue);
    expect(find.byIcon(Icons.cancel), findsWidgets);
    expect(find.byIcon(Icons.check_circle), findsWidgets);
    await settle(t, 6000);
  });

  testWidgets('quiz: untouched, it reveals the answer by itself (hands-free)', (
    t,
  ) async {
    await t.pumpWidget(host(sample('quiz')));
    expect(shown(t, 'The answer'), isFalse);
    await settle(t, 5000);
    expect(shown(t, 'The answer'), isTrue);
  });

  testWidgets(
    'quiz: the reveal follows the voice line when the audio is short',
    (t) async {
      final s = sample('quiz')..['audio_ms'] = 1000;
      await t.pumpWidget(host(s));
      await settle(t, 800);
      expect(shown(t, 'The answer'), isFalse);
      await settle(t, 1000);
      expect(shown(t, 'The answer'), isTrue);
    },
  );

  testWidgets('reduced motion shows the revealed state at once', (t) async {
    await t.pumpWidget(host(sample('quiz'), reduce: true));
    await t.pump(const Duration(milliseconds: 100));
    expect(shown(t, 'The answer'), isTrue);
    await settle(t, 3000);
  });

  testWidgets('true_false: wrong pick shows the verdict', (t) async {
    await t.pumpWidget(host(sample('true_false')));
    await settle(t, 300);
    await t.tap(find.text('False'));
    await settle(t, 800);
    expect(shown(t, 'It is true'), isTrue);
    await settle(t, 5000);
  });

  testWidgets('poll: a vote marks the pick and sends nothing', (t) async {
    await t.pumpWidget(host(sample('poll')));
    await settle(t, 300);
    await t.tap(find.text('Only sometimes'));
    await settle(t, 600);
    expect(find.text('Your vote stays on this device'), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets(
    'guess_number: lock in shows the real number and the signed distance',
    (t) async {
      await t.pumpWidget(host(sample('guess_number')));
      await settle(t, 300);
      await t.tap(find.text('Lock in'));
      await settle(t, 800);
      expect(find.text('98.5%'), findsOneWidget);
      expect(
        find.textContaining('▼'),
        findsOneWidget,
      ); // default guess 50 is below 98.5
      await settle(t, 5000);
    },
  );

  testWidgets('flip_card: a tap turns it to the answer and back', (t) async {
    await t.pumpWidget(host(sample('flip_card')));
    await settle(t, 600);
    expect(find.text('QUESTION'), findsOneWidget);
    await t.tap(find.byType(GestureDetector).last);
    await settle(t, 1000);
    expect(find.text('ANSWER'), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets('slider_compare: dragging the handle switches before to now', (
    t,
  ) async {
    await t.pumpWidget(host(sample('slider_compare')));
    await settle(t, 300);
    expect(find.text('A huge model on many GPUs'), findsOneWidget);
    await t.drag(find.byType(Slider), const Offset(300, 0));
    await settle(t, 800);
    expect(find.text('A tiny model that practises'), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets(
    'slider_compare in Arabic: the handle starts on the right, drag left for now',
    (t) async {
      await t.pumpWidget(
        host(sample('slider_compare'), locale: const Locale('ar')),
      );
      await settle(t, 300);
      expect(find.text('A huge model on many GPUs'), findsOneWidget);
      // "before" (the slider's start) is the label on the right
      expect(
        t.getCenter(find.textContaining('BEFORE')).dx,
        greaterThan(t.getCenter(find.textContaining('NOW')).dx),
      );
      await t.drag(find.byType(Slider), const Offset(-300, 0));
      await settle(t, 800);
      expect(find.text('A tiny model that practises'), findsOneWidget);
      await settle(t, 5000);
    },
  );

  testWidgets('dialogue in Arabic: the researcher speaks from the right', (
    t,
  ) async {
    await t.pumpWidget(
      host(sample('dialogue'), reduce: true, locale: const Locale('ar')),
    );
    await settle(t, 500);
    expect(
      t.getTopRight(find.text('A tiny model can out-reason a giant one.')).dx,
      greaterThan(
        t.getTopRight(find.text('Surely it just memorised the test?')).dx,
      ),
    );
  });

  testWidgets('dialogue: lines appear one by one, a tap shows the next', (
    t,
  ) async {
    await t.pumpWidget(host(sample('dialogue')));
    await settle(t, 300);
    double op(String text) => t
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    expect(op('Surely it just memorised the test?'), 0);
    await t.tap(find.text('A tiny model can out-reason a giant one.'));
    await settle(t, 500);
    expect(op('Surely it just memorised the test?'), 1);
    await settle(t, 6000);
  });

  testWidgets('hot_take: the verdict names itself in words, not only colour', (
    t,
  ) async {
    await t.pumpWidget(host(sample('hot_take')));
    expect(shown(t, 'The paper does not back it up'), isFalse);
    await t.tap(find.textContaining('Bigger models'));
    await settle(t, 800);
    expect(shown(t, 'The paper does not back it up'), isTrue);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets('countdown: counts down to the result by itself; a tap skips', (
    t,
  ) async {
    await t.pumpWidget(host(sample('countdown')));
    await settle(t, 200);
    expect(find.text('3'), findsOneWidget);
    await t.tap(find.text('3'));
    await settle(t, 600);
    expect(find.text('The tiny model'), findsOneWidget);
    await settle(t, 5000);
    await t.pumpWidget(host(sample('countdown')));
    await settle(t, 5500);
    expect(find.text('The tiny model'), findsOneWidget);
  });

  testWidgets('emoji_burst: a tap replays without errors', (t) async {
    await t.pumpWidget(host(sample('emoji_burst')));
    await settle(t, 2000);
    await t.tap(find.text('It works on a phone, offline.'));
    await settle(t, 2000);
    expect(t.takeException(), isNull);
  });

  testWidgets('split_screen: a tap focuses a side, a second tap clears it', (
    t,
  ) async {
    await t.pumpWidget(host(sample('split_screen')));
    await settle(t, 300);
    await t.tap(find.text('Runs on a phone, offline.'));
    await settle(t, 500);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Runs on a phone, offline.'));
    await settle(t, 5000);
  });

  testWidgets('question: reveals the answer on a tap', (t) async {
    await t.pumpWidget(host(sample('question')));
    await settle(t, 300);
    double op() => t
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.text('ANSWER'),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    expect(op(), 0);
    await t.tap(find.textContaining('How can a tiny'));
    await settle(t, 800);
    expect(op(), 1);
    await settle(t, 5000);
  });

  testWidgets('surprise_fact: opens by itself when nobody taps (hands-free)', (
    t,
  ) async {
    await t.pumpWidget(host(sample('surprise_fact')));
    expect(find.textContaining('Guess what'), findsOneWidget);
    await settle(t, 5000);
    expect(find.textContaining('fits on an ordinary phone'), findsOneWidget);
  });

  testWidgets('recap: ticks appear in order and a tap shows all', (t) async {
    await t.pumpWidget(host(sample('recap')));
    await settle(t, 200);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await t.tap(find.textContaining('1. '));
    await settle(t, 500);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
    await settle(t, 5000);
  });

  testWidgets('did_you_know: the extra line fades in on a tap', (t) async {
    await t.pumpWidget(host(sample('did_you_know')));
    await settle(t, 300);
    await t.tap(find.textContaining('The tiny model learned'));
    await settle(t, 700);
    expect(find.text('That cut the cost of training a lot.'), findsOneWidget);
    await settle(t, 5000);
  });

  testWidgets('next_step: shows the button only when there is a link', (
    t,
  ) async {
    await t.pumpWidget(host(sample('next_step')));
    await settle(t, 800);
    expect(find.text('Open the paper'), findsOneWidget);
    final noLink = sample('next_step')..remove('url');
    await t.pumpWidget(host(noLink));
    await settle(t, 800);
    expect(find.text('Open the paper'), findsNothing);
    await settle(t, 5000);
  });
}
