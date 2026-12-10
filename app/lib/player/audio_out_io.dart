import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'audio_out.dart';

/// Android / iOS / desktop: ONE reused player (same semantics as the web element).
AudioOut createAudioOut() => IoAudio(AudioPlayer());

/// Wraps an [AudioPlayer]; the player is a parameter so tests can pass a fake.
class IoAudio implements AudioOut {
  IoAudio(this._player) {
    _player.onPlayerComplete.listen((_) => _finish(AudioResult.ended));
  }

  final AudioPlayer _player;
  Completer<AudioResult>? _current;

  void _finish(AudioResult r) {
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(r);
  }

  @override
  Future<AudioResult> play(String url) {
    _finish(AudioResult.stopped);
    final c = _current = Completer<AudioResult>();
    _player.play(UrlSource(url)).catchError((Object _) {
      if (identical(_current, c)) _finish(AudioResult.failed);
    });
    return c.future;
  }

  @override
  void stop() {
    _finish(AudioResult.stopped);
    _player.stop().catchError((Object _) {});
  }

  @override
  void prime() {} // no autoplay lock outside the browser
}
