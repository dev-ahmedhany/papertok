import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// A schematic world of seven regions (not a geographic map). Regions that the paper mentions are
/// filled, hatched and carry a numbered pin; the legend names each place and its region.
class MapPinsScene extends SceneBase {
  const MapPinsScene({super.key, required super.scene, required super.accent});

  static const regions = {
    'north_america': ('North America', Rect.fromLTWH(0.03, 0.12, 0.26, 0.34)),
    'south_america': ('South America', Rect.fromLTWH(0.15, 0.52, 0.14, 0.38)),
    'europe': ('Europe', Rect.fromLTWH(0.38, 0.1, 0.14, 0.24)),
    'africa': ('Africa', Rect.fromLTWH(0.38, 0.4, 0.18, 0.4)),
    'asia': ('Asia', Rect.fromLTWH(0.56, 0.1, 0.3, 0.38)),
    'oceania': ('Oceania', Rect.fromLTWH(0.7, 0.6, 0.2, 0.24)),
    'world': ('Worldwide', Rect.fromLTWH(0.03, 0.05, 0.9, 0.85)),
  };

  @override
  Widget build(BuildContext context) {
    final pins = objs(scene, 'pins');
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 0.95,
      summary:
          '${pins.length} places: ${pins.map((p) => '${p['place']} (${regions[p['region']]?.$1 ?? p['region']})').join(', ')}',
      painter: (t, loop) => _MapPainter(t, loop, accent, pins),
    );
  }
}

class _MapPainter extends SciencePainter {
  _MapPainter(super.t, super.loop, super.accent, this.pins);
  final List<Map<String, dynamic>> pins;

  @override
  void paint(Canvas canvas, Size size) {
    final map = Rect.fromLTWH(8, 4, size.width - 16, size.height * 0.46);
    final hit = {for (final p in pins) '${p['region']}'};
    final world = hit.contains('world');
    for (final e in MapPinsScene.regions.entries) {
      if (e.key == 'world') continue;
      final r = e.value.$2;
      final rect = Rect.fromLTWH(
        map.left + r.left * map.width,
        map.top + r.top * map.height,
        r.width * map.width,
        r.height * map.height,
      );
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(18));
      final on = world || hit.contains(e.key);
      canvas.drawRRect(
        rr,
        Paint()..color = accent.withValues(alpha: on ? 0.28 * t : 0.06),
      );
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = on ? 3 : 1.5
          ..color = on ? accent : Colors.white.withValues(alpha: 0.3),
      );
      if (on) {
        canvas.save();
        canvas.clipRRect(rr);
        for (double x = -rect.height; x < rect.width; x += 10) {
          canvas.drawLine(
            Offset(rect.left + x, rect.bottom),
            Offset(rect.left + x + rect.height, rect.top),
            Paint()
              ..color = accent.withValues(alpha: 0.35)
              ..strokeWidth = 1.5,
          );
        }
        canvas.restore();
      }
      paintText(
        canvas,
        e.value.$1,
        rect.center + Offset(0, rect.height * 0.34),
        size: 10,
        maxWidth: rect.width,
        color: Colors.white.withValues(alpha: on ? 0.9 : 0.4),
        maxLines: 2,
      );
    }
    final used = <String, int>{};
    for (var i = 0; i < pins.length; i++) {
      final key = '${pins[i]['region']}' == 'world'
          ? 'north_america'
          : '${pins[i]['region']}';
      final r =
          MapPinsScene.regions[key]?.$2 ??
          const Rect.fromLTWH(0.4, 0.4, 0.1, 0.1);
      final k = used[key] = (used[key] ?? 0) + 1;
      final at = Offset(
        map.left + (r.left + r.width * (0.3 + 0.2 * (k - 1))) * map.width,
        map.top + (r.top + r.height * 0.35) * map.height,
      );
      final p = part(t, 0.1 * i, 0.5 + 0.1 * i);
      canvas.drawCircle(at, 11 * p, Paint()..color = Colors.white);
      paintText(
        canvas,
        '${i + 1}',
        at,
        size: 13,
        weight: FontWeight.w700,
        color: const Color(0xFF0B0B12),
        maxLines: 1,
      );
    }
    final n = pins.length;
    final top = size.height * 0.56,
        row = (size.height * 0.44 - 4) / (n == 0 ? 1 : n);
    for (var i = 0; i < n; i++) {
      final y = top + row * (i + 0.5);
      final p = part(t, 0.3 + 0.08 * i, 0.7 + 0.08 * i);
      canvas.drawCircle(Offset(24, y), 11 * p, Paint()..color = Colors.white);
      paintText(
        canvas,
        '${i + 1}',
        Offset(24, y),
        size: 13,
        weight: FontWeight.w700,
        color: const Color(0xFF0B0B12),
        maxLines: 1,
      );
      paintText(
        canvas,
        '${pins[i]['place']}  ·  ${MapPinsScene.regions['${pins[i]['region']}']?.$1 ?? ''}',
        Offset(46, y),
        size: 15,
        align: TextAlign.left,
        weight: FontWeight.w600,
        maxWidth: size.width - 56,
        maxLines: 1,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
