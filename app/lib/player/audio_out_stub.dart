import 'audio_out.dart';

/// Not on the web: no audio element, so every clip "fails" and the voice falls back to TTS.
AudioOut createAudioOut() => _NoAudio();

class _NoAudio implements AudioOut {
  @override
  Future<AudioResult> play(String url) async => AudioResult.failed;
  @override
  void stop() {}
  @override
  void prime() {}
}
