import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/player/voice.dart';

import 'feed_test.dart' show openFeed, closeFeed;

/// A fake speech engine: records what is spoken, and finishes only when told to.
class FakeTts implements TtsEngine {
  final spoken = <String>[];
  int stops = 0;
  Completer<void>? stopGate; // makes stop() slow, to reproduce the mute race
  void Function()? complete;
  Map<String, String>? voice;

  @override
  void onComplete(void Function() callback) => complete = callback;
  @override
  Future<List<Map<String, String>>> voices() async => [
    {'name': 'Samantha', 'locale': 'en-US'},
  ];
  @override
  Future<void> configure(Map<String, String>? v) async => voice = v;
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> stop() async {
    stops++;
    await stopGate?.future;
  }
}

Scene scene(String type, Map<String, dynamic> data) =>
    Scene.fromJson({'type': type, 'ms': 1000, ...data});

void main() {
  late FakeTts tts;
  setUp(() {
    tts = FakeTts();
    Voice.instance.engine = tts;
    Voice.instance.enabled.value = true;
    Voice.instance.allowBrowserTts =
        true; // the workshop build; store builds keep it off
  });
  tearDown(() async {
    Voice.instance.allowBrowserTts = kBrowserTtsDefault;
    Voice.instance.enabled.value = false;
    await Voice.instance.stop();
  });

  test('speakableText reads only the main line of each scene', () {
    expect(speakableText(scene('hook', {'text': 'Hi', 'icon': 'x'})), 'Hi');
    expect(
      speakableText(
        scene('point', {'title': 'T', 'text': 'Body', 'icon': 'x'}),
      ),
      'T. Body',
    );
    expect(
      speakableText(scene('stat', {'value': '98%', 'label': 'accuracy'})),
      '98%. accuracy',
    );
    expect(
      speakableText(
        scene('steps', {
          'title': 'How',
          'items': ['A', 'B'],
        }),
      ),
      'How. A. B',
    );
    expect(
      speakableText(
        scene('compare', {
          'before_label': 'Old',
          'before': 'slow',
          'after_label': 'New',
          'after': 'fast',
        }),
      ),
      'Before. slow. After. fast',
    );
    expect(speakableText(scene('outro', {'text': 'Read it'})), 'Read it');
  });

  test('pickVoice prefers Natural, then Google, then Safari, then en-US', () {
    Map<String, String> v(String n, [String l = 'en-US']) => {
      'name': n,
      'locale': l,
    };
    expect(
      pickVoice([
        v('Google US English'),
        v('Microsoft Aria (Natural)'),
        v('Samantha'),
      ])!['name'],
      'Microsoft Aria (Natural)',
    );
    expect(
      pickVoice([v('Samantha'), v('Google US English')])!['name'],
      'Google US English',
    );
    expect(pickVoice([v('Daniel', 'en-GB'), v('Ava')])!['name'], 'Ava');
    expect(pickVoice([v('Thomas', 'fr-FR'), v('Fred')])!['name'], 'Fred');
    expect(pickVoice([v('Thomas', 'fr-FR')]), isNull);
  });

  test('mute while speak is in flight means no speech', () async {
    tts.stopGate = Completer<void>();
    final result = Voice.instance.speak('Hello there');
    await Future<void>.delayed(Duration.zero);
    Voice.instance.toggle(); // mute while engine.stop() is still pending
    tts.stopGate!.complete();
    expect(await result, isFalse);
    expect(tts.spoken, isEmpty);
  });

  test('a newer speak wins over one that is still starting', () async {
    tts.stopGate = Completer<void>();
    final first = Voice.instance.speak('one');
    await Future<void>.delayed(Duration.zero);
    final second = Voice.instance.speak('two');
    tts.stopGate!.complete();
    expect(await first, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(tts.spoken, ['two']);
    tts.complete!();
    expect(await second, isTrue);
  });

  testWidgets('the scene waits for its speech to finish, then advances', (
    tester,
  ) async {
    await openFeed(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tts.spoken, hasLength(1));
    // The hook scene lasts 3.5 s; speech is still running at 6 s, so we stay on scene 1.
    await tester.pump(const Duration(seconds: 6));
    expect(find.bySemanticsLabel(RegExp('Scene 1 of')), findsWidgets);
    tts.complete!(); // speech ends
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel(RegExp('Scene 2 of')), findsWidgets);
    expect(tts.spoken, hasLength(2));
    await closeFeed(tester);
  });

  testWidgets('with voice off the timing does not change', (tester) async {
    Voice.instance.enabled.value = false;
    await openFeed(tester);
    await tester.pump(const Duration(milliseconds: 3800));
    expect(find.bySemanticsLabel(RegExp('Scene 2 of')), findsWidgets);
    expect(tts.spoken, isEmpty);
    await closeFeed(tester);
  });

  testWidgets('pause stops the speech, resume speaks the scene again', (
    tester,
  ) async {
    await openFeed(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tts.spoken, hasLength(1));
    final stopsBefore = tts.stops;
    await tester.sendKeyEvent(LogicalKeyboardKey.space); // pause
    await tester.pump(const Duration(milliseconds: 100));
    expect(tts.stops, greaterThan(stopsBefore));
    // Even if the cancelled speech reports "done", a paused reel must not advance.
    tts.complete?.call();
    await tester.pump(const Duration(seconds: 5));
    expect(find.bySemanticsLabel(RegExp('Scene 1 of')), findsWidgets);
    expect(tts.spoken, hasLength(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.space); // resume
    await tester.pump(const Duration(milliseconds: 100));
    expect(tts.spoken, hasLength(2));
    expect(tts.spoken[1], tts.spoken[0]);
    await closeFeed(tester);
  });
}
