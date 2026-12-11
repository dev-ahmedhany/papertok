import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/player/audio_out.dart';
import 'package:papertok/player/audio_out_io.dart';

/// Stands in for the real plugin player (no platform channels in tests).
class FakePlayer implements AudioPlayer {
  final complete = StreamController<void>.broadcast(sync: true);
  final played = <String>[];
  int stops = 0;
  Object? playError;

  @override
  Stream<void> get onPlayerComplete => complete.stream;
  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    played.add((source as UrlSource).url);
    if (playError != null) throw playError!;
  }

  @override
  Future<void> stop() async => stops++;

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  late FakePlayer player;
  late IoAudio audio;
  setUp(() {
    player = FakePlayer();
    audio = IoAudio(player);
  });

  test('plays the url and completes when playback is complete', () async {
    final r = audio.play('http://x/v1/a.mp3');
    await Future<void>.delayed(Duration.zero);
    expect(player.played, ['http://x/v1/a.mp3']);
    player.complete.add(null);
    expect(await r, AudioResult.ended);
  });

  test('a playback error is reported as failed', () async {
    player.playError = Exception('no codec');
    expect(await audio.play('http://x/v1/a.mp3'), AudioResult.failed);
  });

  test('stop resets the player and ends a pending play as stopped', () async {
    final r = audio.play('http://x/v1/a.mp3');
    await Future<void>.delayed(Duration.zero);
    audio.stop();
    expect(await r, AudioResult.stopped);
    expect(player.stops, 1);
  });

  test('a new clip replaces the old one on the same player', () async {
    final first = audio.play('http://x/v1/1.mp3');
    final second = audio.play('http://x/v1/2.mp3');
    expect(await first, AudioResult.stopped);
    await Future<void>.delayed(Duration.zero);
    player.complete.add(null);
    expect(await second, AudioResult.ended);
    expect(player.played, ['http://x/v1/1.mp3', 'http://x/v1/2.mp3']);
  });
}
