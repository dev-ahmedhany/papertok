import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api/client.dart';
import '../scenes/scene_level.dart';

/// `GET /v1/app-config`: tells old builds to update. Missing fields mean "no requirement".
class AppConfig {
  const AppConfig({
    this.minBuild = 0,
    this.latestBuild = 0,
    this.message = '',
    this.storeUrl = '',
  });
  final int minBuild, latestBuild;
  final String message, storeUrl;

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    int n(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return AppConfig(
      minBuild: n(j['min_build']),
      latestBuild: n(j['latest_build']),
      message: '${j['message'] ?? ''}',
      storeUrl: '${j['store_url'] ?? j['url'] ?? ''}',
    );
  }

  bool mustUpdate(int build) => minBuild > 0 && build < minBuild;
  bool canUpdate(int build) => latestBuild > 0 && build < latestBuild;
}

/// Fetches the config; ANY problem (offline, 4 s timeout, bad JSON, HTTP error) gives null,
/// and the app then simply opens as usual.
Future<AppConfig?> fetchAppConfig({
  required String platform,
  required int build,
  http.Client? client,
  String base = apiBase,
}) async {
  final c = client ?? http.Client();
  try {
    final uri = Uri.parse('$base/app-config').replace(
      queryParameters: {
        'platform': platform,
        'build': '$build',
        'sv': '$kSceneLevel',
      },
    );
    final res = await c.get(uri).timeout(const Duration(seconds: 4));
    if (res.statusCode != 200) return null;
    final d = jsonDecode(utf8.decode(res.bodyBytes));
    return d is Map<String, dynamic> ? AppConfig.fromJson(d) : null;
  } catch (_) {
    return null;
  }
}
