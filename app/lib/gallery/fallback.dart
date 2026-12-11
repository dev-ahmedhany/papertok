/// Renders a catalog fallback template for a sample scene (wave-5 catalog spec).
///
/// `{field}` takes a text field, `{field|default}` uses a default when it is empty,
/// `{list.0}` / `{list.0.label}` index into lists. Results are cut at a word boundary with "…".
library;

final _slot = RegExp(r'\{([^{}|]+)(?:\|([^{}]*))?\}');

Object? _lookup(Object? from, List<String> path) {
  Object? cur = from;
  for (final p in path) {
    if (cur is Map) {
      cur = cur[p];
    } else if (cur is List) {
      final i = int.tryParse(p);
      cur = (i != null && i >= 0 && i < cur.length) ? cur[i] : null;
    } else {
      return null;
    }
  }
  return cur;
}

String _fill(String template, Map<String, dynamic> scene) =>
    template.replaceAllMapped(_slot, (m) {
      final v = _lookup(scene, m[1]!.split('.'));
      final s = v == null ? '' : '$v';
      return s.isEmpty ? (m[2] ?? '') : s;
    });

/// Cuts [text] to [max] characters at a word boundary, adding "…".
String truncateWords(String text, int max) {
  if (text.length <= max) return text;
  final cut = text.substring(0, max - 1);
  final space = cut.lastIndexOf(' ');
  return '${(space > max ~/ 2 ? cut.substring(0, space) : cut).trimRight()}…';
}

/// Builds the fallback scene JSON for [scene] from [template].
/// [maxLengths] (field -> max chars) are optional; without them nothing is truncated.
Map<String, dynamic> renderFallback(
  Map<String, dynamic> template,
  Map<String, dynamic> scene, {
  Map<String, int> maxLengths = const {},
}) {
  final out = <String, dynamic>{};
  template.forEach((k, v) {
    if (v is String) {
      final s = _fill(v, scene);
      out[k] = maxLengths.containsKey(k) ? truncateWords(s, maxLengths[k]!) : s;
    } else {
      out[k] = v;
    }
  });
  out['ms'] = scene['ms'] ?? 4000;
  return out;
}

/// Max lengths of the level-0 text fields the fallbacks can fill.
const level0Max = {'title': 40, 'text': 140, 'label': 70, 'value': 10};
