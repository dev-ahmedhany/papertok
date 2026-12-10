import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'models.dart';

const String apiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://127.0.0.1:8787/v1');

const List<FeedInfo> defaultFeeds = [
  FeedInfo('hot', 'Hot', 'Hot on alphaXiv'),
  FeedInfo('trending', 'Trending', 'Hugging Face upvotes'),
  FeedInfo('new', 'New', 'Submitted this week'),
];

const List<TrackInfo> defaultTracks = [
  TrackInfo('ai', 'AI'),
  TrackInfo('security', 'Security'),
  TrackInfo('cloud', 'Cloud'),
  TrackInfo('apps', 'Apps & Software'),
  TrackInfo('robotics', 'Robotics'),
  TrackInfo('science', 'Science'),
];

/// Talks to the PaperTok API; if it is unreachable, serves the bundled sample feed
/// (offline / demo mode) so the app is never an empty screen.
class PaperApi {
  PaperApi({http.Client? client, this.base = apiBase}) : _client = client ?? http.Client();

  final http.Client _client;
  final String base;

  /// True once we had to fall back to the bundled sample data.
  bool offline = false;

  Future<FeedPage> feed(String feed, {String? track, int cursor = 0, int limit = 10}) async {
    final q = {'cursor': '$cursor', 'limit': '$limit', 'track': ?track};
    try {
      final uri = Uri.parse('$base/feed/$feed').replace(queryParameters: q);
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}');
      final page = FeedPage.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
      // Nothing written yet (fresh server)? Show the bundled samples instead of a blank screen.
      if (page.items.isEmpty && cursor == 0 && track == null) throw http.ClientException('empty feed');
      offline = false;
      return page;
    } catch (_) {
      offline = true;
      return _sample(track);
    }
  }

  Future<FeedPage> _sample(String? track) async {
    final raw = await rootBundle.loadString('assets/sample-feed.json');
    final page = FeedPage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (track == null) return page;
    return FeedPage(page.items.where((r) => r.track == track).toList(), null);
  }

  Future<Reel?> reel(String id) async {
    try {
      final res = await _client.get(Uri.parse('$base/reel/$id')).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      return Reel.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
