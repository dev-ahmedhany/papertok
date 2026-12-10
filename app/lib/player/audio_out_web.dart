import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'audio_out.dart';

AudioOut createAudioOut() => _WebAudio();

// A silent 0.1 s WAV, played once inside a tap to unlock audio on iOS Safari.
const _silence =
    'data:audio/wav;base64,UklGRiQAAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YQAAAAA=';

class _WebAudio implements AudioOut {
  final web.HTMLAudioElement _el = web.HTMLAudioElement()..preload = 'auto';
  Completer<AudioResult>? _current;

  _WebAudio() {
    _el.addEventListener(
      'ended',
      ((web.Event _) => _finish(AudioResult.ended)).toJS,
    );
    _el.addEventListener(
      'error',
      ((web.Event _) => _finish(AudioResult.failed)).toJS,
    );
  }

  void _finish(AudioResult r) {
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(r);
  }

  @override
  Future<AudioResult> play(String url) {
    _finish(AudioResult.stopped);
    final c = _current = Completer<AudioResult>();
    _el.src = url;
    _el.play().toDart.catchError((Object _) {
      if (identical(_current, c)) _finish(AudioResult.failed);
      return null;
    });
    return c.future;
  }

  @override
  void stop() {
    _finish(AudioResult.stopped);
    _el.pause();
    _el.removeAttribute('src');
    _el.load();
  }

  @override
  void prime() {
    if (_current != null) return;
    _el.src = _silence;
    _el.play().toDart.catchError((Object _) => null);
  }
}
