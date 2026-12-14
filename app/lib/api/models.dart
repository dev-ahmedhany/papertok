/// Tolerant models for reel JSON (SPEC §4). Missing/odd fields never throw here —
/// unknown scene types parse fine; the *player* decides what to do with them.
class Scene {
  const Scene({
    required this.type,
    required this.ms,
    this.data = const {},
    this.audio,
    this.audioMs,
    this.fallback,
  });

  final String type;
  final int ms;
  final Map<String, dynamic> data;

  /// Optional pre-generated voice-over, relative to the API base
  /// (e.g. "audio/2401.00001/0.mp3"), and its length in ms.
  final String? audio;
  final int? audioMs;

  /// A level-0 scene the API may embed for types an old app cannot draw.
  final Scene? fallback;

  factory Scene.fromJson(Map<String, dynamic> j) {
    final a = _s(j['audio']);
    final am = j['audio_ms'];
    return Scene(
      type: _s(j['type']),
      ms: _i(j['ms'], 4000),
      data: j,
      audio: a.isEmpty ? null : a,
      audioMs: am is num ? am.toInt() : int.tryParse('$am'),
      fallback: j['fallback'] is Map
          ? Scene.fromJson(Map<String, dynamic>.from(j['fallback'] as Map))
          : null,
    );
  }

  String str(String key) => _s(data[key]);

  List<String> get items => data['items'] is List
      ? [for (final e in data['items'] as List) _s(e)]
      : const [];
}

class Reel {
  const Reel({
    required this.paperId,
    required this.title,
    required this.authors,
    required this.moreAuthors,
    required this.track,
    required this.category,
    required this.published,
    required this.accent,
    required this.emoji,
    required this.scenes,
    required this.arxivUrl,
    required this.pdfUrl,
    required this.alphaxivUrl,
    this.feedRank,
    this.upvotes,
    this.source = '',
    this.paperUrl = '',
    this.notice = '',
    this.venue = '',
    this.lang = 'en',
  });

  final String paperId, title, track, category, published, accent, emoji;
  final List<String> authors;
  final int moreAuthors;
  final List<Scene> scenes;
  final String arxivUrl, pdfUrl, alphaxivUrl;
  final int? feedRank, upvotes;

  /// Where the paper comes from ("arxiv", "medrxiv"…), its page, and a short notice to show
  /// (e.g. "Preprint, not peer reviewed. Not medical advice."). All optional.
  final String source, paperUrl, notice;

  /// Journal name when the API knows it (optional).
  final String venue;

  /// The language of the reel's text and voice ("en" when the reel is not translated yet, or when
  /// the server is older than the language switch and says nothing).
  final String lang;

  /// The "read the paper" link: the paper's own page when the API gives one.
  String get paperLink => paperUrl.isNotEmpty ? paperUrl : arxivUrl;

  bool get isArxiv => source.isEmpty || source == 'arxiv';

  /// The source's short name for the "Read on ..." button; null when it has none (the app then
  /// says "Paper" in the UI language).
  String? get sourceName => switch (source) {
    '' || 'arxiv' => 'arXiv',
    'medrxiv' => 'medRxiv',
    'biorxiv' => 'bioRxiv',
    // Journal articles: the journal name when it is short enough for a button
    // ("OpenAlex" means nothing to a reader).
    _ => venue.isNotEmpty && venue.length <= 16 ? venue : null,
  };

  /// [sourceName] or the English "Paper" (the player uses the translated word).
  String get sourceLabel => sourceName ?? 'Paper';

  int get totalMs => scenes.fold(0, (a, s) => a + s.ms);

  String get authorLine {
    final base = authors.join(', ');
    return moreAuthors > 0 ? '$base +$moreAuthors more' : base;
  }

  factory Reel.fromJson(Map<String, dynamic> j) {
    final links = j['links'] is Map
        ? Map<String, dynamic>.from(j['links'] as Map)
        : const <String, dynamic>{};
    final id = _s(j['paper_id']);
    return Reel(
      paperId: id,
      title: _s(j['title']),
      authors: j['authors'] is List
          ? [for (final a in j['authors'] as List) _s(a)]
          : const [],
      moreAuthors: _i(j['more_authors'], 0),
      track: _s(j['track'], 'science'),
      category: _s(j['category']),
      published: _s(j['published']),
      accent: _s(j['accent'], 'violet'),
      emoji: _s(j['emoji'], '📄'),
      scenes: j['scenes'] is List
          ? [
              for (final s in j['scenes'] as List)
                if (s is Map) Scene.fromJson(Map<String, dynamic>.from(s)),
            ]
          : const [],
      arxivUrl: _s(links['arxiv'], 'https://arxiv.org/abs/$id'),
      pdfUrl: _s(links['pdf'], 'https://arxiv.org/pdf/$id'),
      alphaxivUrl: _s(links['alphaxiv'], 'https://www.alphaxiv.org/abs/$id'),
      feedRank: j['feed_rank'] is num ? (j['feed_rank'] as num).toInt() : null,
      upvotes: j['upvotes'] is num ? (j['upvotes'] as num).toInt() : null,
      source: _s(j['source']),
      paperUrl: _s(j['paper_url']),
      notice: _s(j['notice']),
      venue: _s(j['venue'] ?? j['journal']).trim(),
      lang: _s(
        j['lang'],
        'en',
      ).trim().toLowerCase().split(RegExp('[-_]')).first,
    );
  }
}

class FeedPage {
  const FeedPage(this.items, this.nextCursor, {this.failed = false});
  final List<Reel> items;
  final int? nextCursor;

  /// The request failed (offline, server error): the screen says so instead of "no reels".
  final bool failed;

  factory FeedPage.fromJson(Map<String, dynamic> j) => FeedPage(
    j['items'] is List
        ? [
            for (final r in j['items'] as List)
              if (r is Map) Reel.fromJson(Map<String, dynamic>.from(r)),
          ]
        : const [],
    j['next_cursor'] is num ? (j['next_cursor'] as num).toInt() : null,
  );
}

/// A feed tab: its id and its (translated) name and detail.
class FeedInfo {
  const FeedInfo(this.id, this.title, this.subtitle);
  final String id, title, subtitle;
}

/// One arXiv archive for the "All topics" picker (`/v1/archives`).
class ArchiveInfo {
  const ArchiveInfo(this.id, this.title, this.reels);
  final String id, title;
  final int reels;
}

class TrackInfo {
  const TrackInfo(this.id, this.title);
  final String id, title;
}

String _s(Object? v, [String fallback = '']) =>
    v == null ? fallback : v.toString();
int _i(Object? v, int fallback) => v is num ? v.toInt() : fallback;
