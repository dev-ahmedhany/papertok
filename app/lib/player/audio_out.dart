/// How a clip ended.
enum AudioResult { ended, failed, stopped }

/// One reused audio output (on the web: ONE <audio> element, so iOS Safari keeps the
/// unlock from the first tap). An interface so tests can use a fake.
abstract class AudioOut {
  /// Plays [url]; completes when it ended, failed to load/play, or was stopped.
  Future<AudioResult> play(String url);

  /// Pauses and resets the element; a pending [play] completes with `stopped`.
  void stop();

  /// Call from a user tap: lets mobile browsers allow later, non-tap playback.
  void prime();
}
