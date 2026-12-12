import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../scenes/scene_level.dart';
import '../interests/interest.dart';
import 'models.dart';

/// Defaults to the public API so a build made without flags still works.
/// Local development: --dart-define=API_BASE=http://127.0.0.1:8787/v1
const String apiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://paperreels.zadcode.com/v1', // Cloudflare-cached; /v1/auth and /v1/me are routed to the accounts service
);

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
  PaperApi({http.Client? client, this.base = apiBase})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String base;

  /// True once we had to fall back to the bundled sample data.
  bool offline = false;

  Future<FeedPage> feed(
    String feed, {
    String? track,
    String? archive,
    int cursor = 0,
    int limit = 10,
  }) async {
    final q = {
      'cursor': '$cursor',
      'limit': '$limit',
      'sv': '$kSceneLevel',
      'track': ?track,
      'archive': ?archive,
    };
    try {
      final uri = Uri.parse('$base/feed/$feed').replace(queryParameters: q);
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        throw http.ClientException('HTTP ${res.statusCode}');
      }
      final page = FeedPage.fromJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
      );
      // Nothing written yet (fresh server)? Show the bundled samples instead of a blank screen.
      if (page.items.isEmpty && cursor == 0 && track == null) {
        throw http.ClientException('empty feed');
      }
      offline = false;
      return page;
    } catch (_) {
      offline = true;
      return _sample(track);
    }
  }

  Future<FeedPage> _loadSample() async {
    final raw = await rootBundle.loadString('assets/sample-feed.json');
    return FeedPage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// `GET /interest/{slug}` (aliases resolve to the canonical slug). Null for unknown, not ready,
  /// or ANY error: the caller then just shows the normal home.
  Future<Interest?> interest(String slug) async {
    try {
      final res = await _client
          .get(
            Uri.parse('$base/interest/${Uri.encodeComponent(slug)}')
                .replace(queryParameters: {'sv': '$kSceneLevel'}),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      return Interest.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
    } catch (_) {
      return null;
    }
  }

  /// `GET /interest/{slug}/feed`; an error gives an empty page (the feed shows Retry).
  Future<FeedPage> interestFeed(
    String slug, {
    int cursor = 0,
    int limit = 10,
  }) async {
    try {
      final uri = Uri.parse('$base/interest/${Uri.encodeComponent(slug)}/feed')
          .replace(
            queryParameters: {
              'cursor': '$cursor',
              'limit': '$limit',
              'sv': '$kSceneLevel',
            },
          );
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const FeedPage([], null, failed: true);
      return FeedPage.fromJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return const FeedPage([], null, failed: true);
    }
  }

  /// arXiv archives from `/v1/archives`. Archives without reels are left out; any error gives
  /// an empty list (the picker is then simply hidden).
  Future<List<ArchiveInfo>> archives() async {
    try {
      final res = await _client
          .get(
            Uri.parse('$base/archives')
                .replace(queryParameters: {'sv': '$kSceneLevel'}),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return const [];
      final list = jsonDecode(utf8.decode(res.bodyBytes));
      return [
        if (list is List)
          for (final a in list)
            if (a is Map &&
                a['id'] != null &&
                (a['reels'] is num) &&
                (a['reels'] as num) > 0)
              ArchiveInfo(
                a['id'].toString(),
                (a['title'] ?? a['id']).toString(),
                (a['reels'] as num).toInt(),
              ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Track chips from `/v1/tracks`; the fixed list from SPEC §2 is the fallback.
  Future<List<TrackInfo>> tracks() async {
    try {
      final res = await _client
          .get(
            Uri.parse('$base/tracks')
                .replace(queryParameters: {'sv': '$kSceneLevel'}),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return defaultTracks;
      final list = jsonDecode(utf8.decode(res.bodyBytes));
      final out = <TrackInfo>[
        if (list is List)
          for (final t in list)
            if (t is Map && t['id'] != null)
              TrackInfo(t['id'].toString(), (t['title'] ?? t['id']).toString()),
      ];
      return out.isEmpty ? defaultTracks : out;
    } catch (_) {
      return defaultTracks;
    }
  }

  /// Loads saved reels by id (API first, bundled samples as fallback). Unknown ids are skipped.
  Future<List<Reel>> reelsByIds(Iterable<String> ids) async {
    final out = <Reel>[];
    FeedPage? sample;
    for (final id in ids) {
      var r = await reel(id);
      if (r == null) {
        sample ??= await _loadSample();
        for (final s in sample.items) {
          if (s.paperId == id) r = s;
        }
      }
      if (r != null) out.add(r);
    }
    return out;
  }

  Future<FeedPage> _sample(String? track) async {
    final page = await _loadSample();
    if (track == null) return page;
    return FeedPage(page.items.where((r) => r.track == track).toList(), null);
  }

  Future<Reel?> reel(String id) async {
    try {
      final res = await _client
          .get(
            Uri.parse('$base/reel/$id')
                .replace(queryParameters: {'sv': '$kSceneLevel'}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      return Reel.fromJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }
}
