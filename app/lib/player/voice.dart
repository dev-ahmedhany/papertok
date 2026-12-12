import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../api/client.dart' show apiBase;
import '../api/models.dart';
import 'audio_out.dart';
import 'audio_out_stub.dart'
    if (dart.library.js_interop) 'audio_out_web.dart'
    if (dart.library.io) 'audio_out_io.dart'
    as platform;

/// What the voice-over reads for a scene: only the main line, not every field.
String speakableText(Scene s) {
  final parts = switch (s.type) {
    'point' => [s.str('title'), s.str('text')],
    'stat' => [s.str('value'), s.str('label')],
    'steps' => [s.str('title'), ...s.items],
    'compare' => ['Before', s.str('before'), 'After', s.str('after')],
    // hook, why, outro; newer scene families have no `text`, they carry a spoken `caption`
    _ => [s.str('text').isNotEmpty ? s.str('text') : s.str('caption')],
  };
  return parts.where((e) => e.isNotEmpty).join('. ');
}

/// Best available English voice. Order: Edge "Natural", Chrome "Google US English",
/// Safari's good voices, then any en-US voice. Returns null to keep the default.
Map<String, String>? pickVoice(List<Map<String, String>> voices) {
  bool english(Map<String, String> v) =>
      (v['locale'] ?? '').replaceAll('_', '-').toLowerCase().startsWith('en');
  bool us(Map<String, String> v) =>
      (v['locale'] ?? '').replaceAll('_', '-').toLowerCase() == 'en-us';
  final en = voices.where(english).toList()
    ..sort(
      (a, b) => (us(b) ? 1 : 0) - (us(a) ? 1 : 0),
    ); // en-US first (stable enough)
  for (final wanted in const [
    ['Natural'],
    ['Google US English'],
    ['Samantha', 'Ava', 'Premium', 'Enhanced'],
  ]) {
    for (final name in wanted) {
      for (final v in en) {
        if ((v['name'] ?? '').contains(name)) return v;
      }
    }
  }
  for (final v in en) {
    if (us(v)) return v;
  }
  return null;
}

/// The little part of flutter_tts we use, so tests can plug in a fake.
abstract class TtsEngine {
  void onComplete(void Function() callback);
  Future<List<Map<String, String>>> voices();
  Future<void> configure(Map<String, String>? voice);
  Future<void> speak(String text);
  Future<void> stop();
}

class FlutterTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();

  @override
  void onComplete(void Function() callback) =>
      _tts.setCompletionHandler(callback);

  @override
  Future<List<Map<String, String>>> voices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) return [];
    return [
      for (final v in raw)
        if (v is Map) {for (final e in v.entries) '${e.key}': '${e.value}'},
    ];
  }

  @override
  Future<void> configure(Map<String, String>? voice) async {
    await _tts.setLanguage('en-US');
    if (voice != null && voice['name'] != null) {
      await _tts.setVoice({
        'name': voice['name']!,
        'locale': voice['locale'] ?? 'en-US',
      });
    }
    // On the web 1.0 is normal speed; on phones 0.5 is.
    await _tts.setSpeechRate(kIsWeb ? 1.0 : 0.5);
  }

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() => _tts.stop();
}

/// Store builds never use the browser/system voice: it sounds bad, so a scene without a working
/// clip plays silently (text on screen, advance on its normal reading time). The workshop build
/// can switch it on with --dart-define=BROWSER_TTS=true.
const bool kBrowserTtsDefault = bool.fromEnvironment('BROWSER_TTS');

/// Optional voice-over: reads each scene aloud when switched on.
///
/// [speak] resolves to true only when the speech finished by itself. Every await is
/// followed by a check of [_gen], so a mute, a pause or a newer scene always wins.
class Voice {
  Voice._();
  static final Voice instance = Voice._();

  final ValueNotifier<bool> enabled = ValueNotifier(false);

  /// May the system voice read a scene that has no (working) clip? Off in store builds.
  bool allowBrowserTts = kBrowserTtsDefault;
  TtsEngine? _engine;
  TtsEngine get engine => _engine ??= FlutterTtsEngine();
  set engine(TtsEngine e) {
    _engine = e;
    _ready = null;
  }

  int _gen = 0;
  Object? _owner;
  Completer<void>? _done;
  Future<void>? _ready;
  AudioOut? _audio;
  AudioOut get audio => _audio ??= platform.createAudioOut();
  set audio(AudioOut a) => _audio = a;

  void toggle() {
    enabled.value = !enabled.value;
    if (enabled.value) {
      audio.prime(); // inside the tap: keeps mobile browsers' audio unlocked
    } else {
      stop();
    }
  }

  Future<void> _prepare() => _ready ??= () async {
    engine.onComplete(() {
      final d = _done;
      if (d != null && !d.isCompleted) d.complete();
    });
    var voices = await engine.voices();
    // Browsers load their voices late: ask a few times before giving up.
    for (var i = 0; i < 5 && voices.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      voices = await engine.voices();
    }
    await engine.configure(pickVoice(voices));
  }();

  /// Speaks [text]; completes when the speech has ended. true = finished naturally,
  /// false = cancelled (mute, pause, newer scene) or failed.
  ///
  /// With [audioUrl] the pre-generated clip is played; if it errors, [text] is spoken
  /// by the browser voice instead, but only when [allowBrowserTts] is on (never in store builds).
  Future<bool> speak(
    String text, {
    Object? owner,
    String? audioUrl,
    int? audioMs,
  }) async {
    final gen = ++_gen;
    _owner = owner;
    _finish();
    _audio?.stop();
    if (!enabled.value || (text.isEmpty && audioUrl == null)) return false;
    try {
      if (audioUrl != null) {
        final limit = Duration(milliseconds: (audioMs ?? 60000) + 5000);
        final r = await audio
            .play(audioUrl)
            .timeout(limit, onTimeout: () => AudioResult.ended);
        if (gen != _gen || !enabled.value) return false; // muted / newer scene
        if (r == AudioResult.ended) return true;
        if (r == AudioResult.stopped) return false;
        // failed (404, offline...): the browser voice only if allowed, else stay silent
      }
      if (text.isEmpty || !allowBrowserTts) return false;
      await _prepare();
      if (gen != _gen || !enabled.value) return false;
      await engine.stop();
      if (gen != _gen || !enabled.value) return false;
      final done = _done = Completer<void>();
      await engine.speak(text);
      if (gen != _gen) return false;
      // Safety net: never hold a scene forever if the browser forgets to call back.
      final limit = Duration(milliseconds: 4000 + text.length * 120);
      await done.future.timeout(limit, onTimeout: () {});
      return gen == _gen && enabled.value;
    } catch (_) {
      // Voice is a nice-to-have; never break the reel because of it.
      return false;
    }
  }

  /// Cancels any speech right now. With [owner], only if that owner is the one speaking.
  Future<void> stop({Object? owner}) async {
    if (owner != null && !identical(owner, _owner)) return;
    _gen++;
    _finish();
    _audio?.stop();
    try {
      await engine.stop();
    } catch (_) {}
  }

  void _finish() {
    final d = _done;
    if (d != null && !d.isCompleted) d.complete();
    _done = null;
  }
}

/// Full URL of a scene's pre-generated voice-over, or null if it has none.
String? audioUrl(Scene s) {
  final a = s.audio;
  if (a == null) return null;
  if (a.startsWith('http')) return a;
  return '$apiBase/${a.startsWith('/') ? a.substring(1) : a}';
}
