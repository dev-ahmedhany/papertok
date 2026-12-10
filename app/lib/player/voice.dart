import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Optional voice-over: reads each scene aloud when switched on.
class Voice {
  Voice._();
  static final Voice instance = Voice._();

  final ValueNotifier<bool> enabled = ValueNotifier(false);
  FlutterTts? _tts;

  void toggle() {
    enabled.value = !enabled.value;
    if (!enabled.value) stop();
  }

  Future<void> speak(String text) async {
    if (!enabled.value || text.isEmpty) return;
    try {
      _tts ??= FlutterTts();
      await _tts!.stop();
      await _tts!.speak(text);
    } catch (_) {
      // Voice is a nice-to-have; never break the reel because of it.
    }
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}
