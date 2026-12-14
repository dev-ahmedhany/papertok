/// One interest (a field like dentistry) from `GET /v1/interest/{slug}`.
class Interest {
  const Interest({
    required this.slug,
    required this.title,
    this.audience = '',
    this.headline = '',
    this.description = '',
    this.lang = 'en',
  });
  final String slug, title, audience, headline, description;

  /// The language of the texts (the server answers in the `lang=` it was asked for).
  final String lang;

  /// null = not usable (missing slug, or the server says it is not ready).
  static Interest? fromJson(Object? j) {
    if (j is! Map) return null;
    final slug = '${j['slug'] ?? ''}';
    if (slug.isEmpty || j['ready'] == false || j['disabled'] == true) {
      return null;
    }
    final title = '${j['title'] ?? ''}';
    return Interest(
      slug: slug,
      title: title.isEmpty ? slug : title,
      audience: '${j['audience'] ?? ''}',
      headline: '${j['headline'] ?? ''}',
      description: '${j['description'] ?? ''}',
      lang: '${j['lang'] ?? 'en'}',
    );
  }

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'title': title,
    'audience': audience,
    'headline': headline,
    'description': description,
    'lang': lang,
  };
}

final _slugPattern = RegExp(r'^[a-z][a-z0-9-]{1,30}$');

/// These can never be interest slugs: they belong to the site (same list as the API catalog).
const reservedPaths = {
  'gallery',
  'privacy',
  'terms',
  'support',
  'delete-account',
  'v1',
  'og',
  'well-known',
  'assets',
  'icons',
  'canvaskit',
  'favicon',
  'manifest',
  'index',
  'app',
  'api',
  'login',
  'signin',
  'me',
  'admin',
};

/// Static pages of the site. On Android an App Link can bring them into the app; they open in an
/// in-app browser tab (an external intent would loop straight back here).
const legalPaths = {'privacy', 'terms', 'support', 'delete-account'};

List<String> _segments(String path) => [
  for (final s in path.split('/'))
    if (s.isNotEmpty) s,
];

/// `/dentistry` -> `dentistry`. Null for the home page, deeper paths, reserved words and junk.
String? interestSlugFromPath(String path) {
  final seg = _segments(path);
  if (seg.length != 1) return null;
  final s = seg.first.toLowerCase();
  if (reservedPaths.contains(s) || !_slugPattern.hasMatch(s)) return null;
  return s;
}

/// `/privacy/` -> true.
bool isLegalPath(String path) {
  final seg = _segments(path);
  return seg.isNotEmpty && legalPaths.contains(seg.first.toLowerCase());
}
