import '../../api/models.dart';

/// The canvas scene as plain data: up to 24 primitives on a 9x16 grid, each with up to 8 keyframes.
/// Parsing is forgiving: a primitive that lacks what it needs to be drawn is dropped, never a crash.
const int gridCols = 9, gridRows = 16, maxPrims = 24, maxKeys = 8;

const _prims = {
  'text',
  'counter',
  'bar',
  'line',
  'arrow',
  'shape',
  'icon',
  'emoji',
};
const roles = {'accent', 'positive', 'negative', 'neutral', 'muted'};

class Keyframe {
  const Keyframe(this.at, {this.opacity, this.scale, this.dx, this.dy});
  final double at;
  final double? opacity, scale, dx, dy;
}

class Prim {
  const Prim({
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.x2,
    this.y2,
    this.text = '',
    this.value,
    this.from,
    this.of,
    this.unit = '',
    this.icon = '',
    this.emoji = '',
    this.shape = 'rounded',
    this.role = 'accent',
    this.keys = const [],
  });

  final String kind;
  final int x, y, w, h; // cells
  final int? x2, y2; // line / arrow end, in grid lines (0..9, 0..16)
  final String text, unit, icon, emoji, shape, role;
  final double? value, from, of;
  final List<Keyframe> keys;

  /// What a screen reader should say about this primitive ('' = nothing).
  String get spoken {
    switch (kind) {
      case 'text':
        return text;
      case 'counter':
      case 'bar':
        final v = value == null ? '' : '${formatNumber(value!, value!)}$unit';
        return [text, v].where((e) => e.isNotEmpty).join(' ');
      default:
        return text;
    }
  }
}

double? _d(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
int? _i(Object? v) => v is num && v.isFinite ? v.round() : null;
String _s(Object? v) => v is String ? v : '';

/// Number as the scene shows it: as many decimals as [like] has (max 3).
String formatNumber(double v, double like) {
  final s = like.toString();
  final dot = s.indexOf('.');
  var decimals = dot < 0 ? 0 : s.length - dot - 1;
  if (s.contains('e')) decimals = 0;
  if (decimals == 1 && s.endsWith('.0')) decimals = 0;
  return v.toStringAsFixed(decimals.clamp(0, 3));
}

List<Prim> parsePrims(Scene scene) {
  final raw = scene.data['items'];
  if (raw is! List) return const [];
  final out = <Prim>[];
  for (final e in raw.take(maxPrims)) {
    if (e is! Map) continue;
    final kind = _s(e['prim']);
    if (!_prims.contains(kind)) continue;
    final x = (_i(e['x']) ?? 0).clamp(0, gridCols - 1);
    final y = (_i(e['y']) ?? 0).clamp(0, gridRows - 1);
    final defW = kind == 'text' || kind == 'bar' || kind == 'counter'
        ? gridCols - x
        : 2;
    final defH =
        {
          'text': 1,
          'counter': 2,
          'bar': 2,
          'shape': 3,
          'icon': 2,
          'emoji': 2,
        }[kind] ??
        1;
    final w = (_i(e['w']) ?? defW).clamp(1, gridCols - x);
    final h = (_i(e['h']) ?? defH).clamp(1, gridRows - y);
    final text = _s(e['text']), value = _d(e['value']);
    final x2 = _i(e['x2']), y2 = _i(e['y2']);
    // what each primitive needs to be drawn at all
    switch (kind) {
      case 'text':
        if (text.isEmpty) continue;
      case 'counter':
      case 'bar':
        if (value == null) continue;
      case 'line':
      case 'arrow':
        if (x2 == null || y2 == null) continue;
      case 'icon':
        if (_s(e['icon']).isEmpty) continue;
      case 'emoji':
        if (_s(e['emoji']).isEmpty) continue;
    }
    final role = _s(e['role']);
    final keys = <Keyframe>[];
    if (e['keys'] is List) {
      for (final k in (e['keys'] as List).take(maxKeys)) {
        if (k is! Map || _d(k['at']) == null) continue;
        keys.add(
          Keyframe(
            _d(k['at'])!.clamp(0.0, 1.0),
            opacity: _d(k['opacity'])?.clamp(0.0, 1.0),
            scale: _d(k['scale'])?.clamp(0.1, 3.0),
            dx: _d(k['dx'])?.clamp(-9.0, 9.0),
            dy: _d(k['dy'])?.clamp(-16.0, 16.0),
          ),
        );
      }
      keys.sort((a, b) => a.at.compareTo(b.at));
    }
    out.add(
      Prim(
        kind: kind,
        x: x,
        y: y,
        w: w,
        h: h,
        x2: x2?.clamp(0, gridCols),
        y2: y2?.clamp(0, gridRows),
        text: text,
        value: value,
        from: _d(e['from']),
        of: _d(e['of']),
        unit: _s(e['unit']),
        icon: _s(e['icon']),
        emoji: _s(e['emoji']),
        shape: _s(e['shape']).isEmpty ? 'rounded' : _s(e['shape']),
        role: roles.contains(role) ? role : 'accent',
        keys: keys,
      ),
    );
  }
  return out;
}

/// The pose of a primitive at time [t] (0..1 of the entrance). Each property is interpolated between the
/// keyframes that set it and held before the first and after the last. Without keyframes a primitive
/// simply fades in, one after the other ([index] of [count]).
({double opacity, double scale, double dx, double dy}) poseAt(
  Prim p,
  double t,
  int index,
  int count,
) {
  double prop(double? Function(Keyframe) get, double fallback) {
    final pts = [
      for (final k in p.keys)
        if (get(k) != null) (k.at, get(k)!),
    ];
    if (pts.isEmpty) return fallback;
    if (t <= pts.first.$1) return pts.first.$2;
    for (var i = 1; i < pts.length; i++) {
      if (t <= pts[i].$1) {
        final (a0, v0) = pts[i - 1];
        final (a1, v1) = pts[i];
        return a1 == a0 ? v1 : v0 + (v1 - v0) * ((t - a0) / (a1 - a0));
      }
    }
    return pts.last.$2;
  }

  var opacity = prop((k) => k.opacity, 1);
  if (p.keys.every((k) => k.opacity == null)) {
    final start = count <= 1 ? 0.0 : 0.6 * index / count;
    opacity = ((t - start) / 0.2).clamp(0.0, 1.0);
  }
  return (
    opacity: opacity,
    scale: prop((k) => k.scale, 1),
    dx: prop((k) => k.dx, 0),
    dy: prop((k) => k.dy, 0),
  );
}
