import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:papertok/api/client.dart';
import 'package:papertok/api/models.dart';
import 'package:papertok/player/audio_out.dart';
import 'package:papertok/player/voice.dart';

import 'feed_test.dart' show openFeed, closeFeed;
import 'voice_test.dart' show FakeTts;

/// A fake audio element: records urls, and ends/fails only when the test says so.
class FakeAudio implements AudioOut {
  final played = <String>[];
  int stops = 0;
  Completer<AudioResult>? _c;

  @override
  Future<AudioResult> play(String url) {
    _c?.complete(AudioResult.stopped);
    played.add(url);
    return (_c = Completer<AudioResult>()).future;
  }

  @override
  void stop() {
    stops++;
    final c = _c;
    _c = null;
    if (c != null && !c.isCompleted) c.complete(AudioResult.stopped);
  }

  @override
  void prime() {}

  void end() => _c?.complete(AudioResult.ended);
  void fail() => _c?.complete(AudioResult.failed);
}

void main() {
  late FakeTts tts;
  late FakeAudio audio;
  setUp(() {
    tts = FakeTts();
    audio = FakeAudio();
    Voice.instance.engine = tts;
    Voice.instance.audio = audio;
    Voice.instance.enabled.value = true;
    Voice.instance.allowBrowserTts =
        true; // the workshop build; store builds keep it off
  });
  tearDown(() async {
    Voice.instance.allowBrowserTts = kBrowserTtsDefault;
    Voice.instance.enabled.value = false;
    await Voice.instance.stop();
  });

  test('Scene parses audio and audio_ms tolerantly', () {
    final s = Scene.fromJson({
      'type': 'hook',
      'ms': 100,
      'audio': 'audio/p/0.mp3',
      'audio_ms': 6500,
    });
    expect(s.audio, 'audio/p/0.mp3');
    expect(s.audioMs, 6500);
    final none = Scene.fromJson({'type': 'hook', 'ms': 100});
    expect(none.audio, isNull);
    expect(none.audioMs, isNull);
    final odd = Scene.fromJson({'type': 'hook', 'audio': 5, 'audio_ms': 'x'});
    expect(odd.audioMs, isNull);
    expect(audioUrl(s), '$apiBase/audio/p/0.mp3');
    expect(audioUrl(none), isNull);
  });

  test('plays the audio URL when audio is present, not TTS', () async {
    final r = Voice.instance.speak('Hello', audioUrl: 'http://x/v1/a.mp3');
    await Future<void>.delayed(Duration.zero);
    expect(audio.played, ['http://x/v1/a.mp3']);
    expect(tts.spoken, isEmpty);
    audio.end();
    expect(await r, isTrue);
    expect(tts.spoken, isEmpty);
  });

  test('uses TTS when the scene has no audio', () async {
    final r = Voice.instance.speak('Hello');
    await Future<void>.delayed(Duration.zero);
    expect(audio.played, isEmpty);
    expect(tts.spoken, ['Hello']);
    tts.complete!();
    expect(await r, isTrue);
  });

  test('an audio error falls back to TTS for that scene', () async {
    final r = Voice.instance.speak('Hello', audioUrl: 'http://x/v1/a.mp3');
    await Future<void>.delayed(Duration.zero);
    audio.fail();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(tts.spoken, ['Hello']);
    tts.complete!();
    expect(await r, isTrue);
  });

  group('store build: never the browser voice', () {
    setUp(() => Voice.instance.allowBrowserTts = false);

    test('the default of a build without BROWSER_TTS is off', () {
      expect(kBrowserTtsDefault, isFalse);
    });

    test(
      'a scene without a clip is silent (no TTS) and does not wait',
      () async {
        final ok = await Voice.instance.speak('Hello there');
        expect(ok, isFalse);
        expect(tts.spoken, isEmpty);
        expect(audio.played, isEmpty);
      },
    );

    test(
      'a clip that fails (404) stays silent instead of falling back',
      () async {
        final f = Voice.instance.speak('Hello', audioUrl: 'http://x/a.mp3');
        await Future<void>.delayed(Duration.zero);
        audio.fail();
        expect(await f, isFalse);
        expect(tts.spoken, isEmpty);
      },
    );

    test('a clip that exists still plays', () async {
      final f = Voice.instance.speak('Hello', audioUrl: 'http://x/a.mp3');
      await Future<void>.delayed(Duration.zero);
      audio.end();
      expect(await f, isTrue);
      expect(audio.played, ['http://x/a.mp3']);
      expect(tts.spoken, isEmpty);
    });
  });

  test('mute while the audio is starting means silence', () async {
    final r = Voice.instance.speak('Hello', audioUrl: 'http://x/v1/a.mp3');
    await Future<void>.delayed(Duration.zero);
    Voice.instance.toggle(); // mute
    audio.fail(); // even a late failure must not start TTS
    expect(await r, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(tts.spoken, isEmpty);
    expect(audio.stops, greaterThan(0));
  });

  test('a stale scene never plays after a newer one', () async {
    final first = Voice.instance.speak('one', audioUrl: 'http://x/v1/1.mp3');
    final second = Voice.instance.speak('two', audioUrl: 'http://x/v1/2.mp3');
    expect(await first, isFalse);
    audio.end();
    expect(await second, isTrue);
  });

  testWidgets('pause stops the audio; the scene waits for it to end', (
    tester,
  ) async {
    // Same fixture feed, but every scene points at an audio clip.
    await openFeedWithAudio(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.played, hasLength(1));
    expect(audio.played.single, '$apiBase/audio/a/0.mp3');
    await tester.pump(const Duration(seconds: 6)); // longer than scene ms
    expect(find.bySemanticsLabel(RegExp('Scene 1 of')), findsWidgets);
    final stopsBefore = audio.stops;
    await tester.sendKeyEvent(LogicalKeyboardKey.space); // pause
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.stops, greaterThan(stopsBefore));
    await tester.sendKeyEvent(LogicalKeyboardKey.space); // resume
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.played, hasLength(2));
    audio.end();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel(RegExp('Scene 2 of')), findsWidgets);
    await closeFeed(tester);
  });
}

Future<void> openFeedWithAudio(WidgetTester tester) async {
  final feed = jsonDecode(
    File('../fixtures/sample-feed.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (final r in feed['items'] as List) {
    final scenes = (r as Map)['scenes'] as List;
    for (var i = 0; i < scenes.length; i++) {
      (scenes[i] as Map)['audio'] = 'audio/a/$i.mp3';
      scenes[i]['audio_ms'] = 5000;
    }
  }
  final api = PaperApi(
    base: 'http://test/v1',
    client: MockClient((req) async {
      final ok = req.url.path.contains('/feed/');
      return http.Response(
        ok ? jsonEncode(feed) : '{}',
        ok ? 200 : 404,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  await openFeed(tester, api: api);
}
