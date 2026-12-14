import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A schematic world of seven regions (not a geographic map). Regions that the paper mentions are
/// filled, hatched and carry a numbered pin; the legend names each place and its region.
class MapPinsScene extends SceneBase {
  const MapPinsScene({super.key, required super.scene, required super.accent});

  /// Where each region sits on the schematic world (the map stays left-to-right in every language).
  static const regions = {
    'north_america': Rect.fromLTWH(0.03, 0.08, 0.28, 0.42),
    'south_america': Rect.fromLTWH(0.09, 0.54, 0.22, 0.42),
    'europe': Rect.fromLTWH(0.37, 0.04, 0.17, 0.36),
    'africa': Rect.fromLTWH(0.38, 0.44, 0.18, 0.42),
    'asia': Rect.fromLTWH(0.56, 0.08, 0.3, 0.4),
    'oceania': Rect.fromLTWH(0.66, 0.58, 0.24, 0.3),
    'world': Rect.fromLTWH(0.03, 0.05, 0.9, 0.85),
  };

  /// A region's name in the UI language (an unknown id is shown as written).
  static String regionName(AppLocalizations l, String id) => switch (id) {
    'north_america' => l.sciRegionNorthAmerica,
    'south_america' => l.sciRegionSouthAmerica,
    'europe' => l.sciRegionEurope,
    'africa' => l.sciRegionAfrica,
    'asia' => l.sciRegionAsia,
    'oceania' => l.sciRegionOceania,
    'world' => l.sciRegionWorld,
    _ => id.replaceAll('_', ' '),
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pins = objs(scene, 'pins');
    final names = {for (final id in regions.keys) id: regionName(l, id)};
    final rtl = isRtl(context);
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 0.9,
      summary: l.sciMapSummary(
        pins.length,
        pins
            .map((p) => '${p['place']} (${regionName(l, '${p['region']}')})')
            .join(', '),
      ),
      painter: (t, loop) => _MapPainter(t, loop, accent, pins, names, rtl),
    );
  }
}

class _MapPainter extends SciencePainter {
  _MapPainter(
    super.t,
    super.loop,
    super.accent,
    this.pins,
    this.names,
    this.rtl,
  );
  final List<Map<String, dynamic>> pins;

  /// Region id -> its name in the UI language.
  final Map<String, String> names;

  /// Right-to-left UI: the legend's numbers sit on the right and its lines are right-aligned.
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final map = Rect.fromLTWH(8, 4, size.width - 16, size.height * 0.5);
    final hit = {for (final p in pins) '${p['region']}'};
    final world = hit.contains('world');
    for (final e in MapPinsScene.regions.entries) {
      if (e.key == 'world') continue;
      final r = e.value;
      final name = names[e.key] ?? e.key;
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
          ..strokeWidth = on ? 3 : 2
          ..color = on ? accent : Colors.white.withValues(alpha: 0.55),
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
      // names are 12px; a word never breaks, so the label may be a little wider than its region
      final longest = name
          .split(' ')
          .map((word) => textWidth(word, 12))
          .reduce(math.max);
      paintText(
        canvas,
        name,
        Offset(
          rect.center.dx,
          rect.bottom - 3,
        ), // sits on the bottom edge, under the pin
        away: const Offset(0, -1),
        size: 12,
        maxWidth: math.max(rect.width - 2, longest + 2),
        within: map,
        chip: true,
        color: Colors.white.withValues(alpha: on ? 0.95 : 0.75),
        maxLines: 2,
      );
    }
    final used = <String, int>{};
    for (var i = 0; i < pins.length; i++) {
      final key = '${pins[i]['region']}' == 'world'
          ? 'north_america'
          : '${pins[i]['region']}';
      final r =
          MapPinsScene.regions[key] ?? const Rect.fromLTWH(0.4, 0.4, 0.1, 0.1);
      final k = used[key] = (used[key] ?? 0) + 1;
      final at = Offset(
        map.left + (r.left + r.width * (0.3 + 0.2 * (k - 1))) * map.width,
        map.top + (r.top + r.height * 0.26) * map.height,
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
    final top = size.height * 0.58,
        row = (size.height * 0.42 - 4) / (n == 0 ? 1 : n);
    final numX = rtl ? size.width - 24 : 24.0;
    for (var i = 0; i < n; i++) {
      final y = top + row * (i + 0.5);
      final p = part(t, 0.3 + 0.08 * i, 0.7 + 0.08 * i);
      canvas.drawCircle(Offset(numX, y), 11 * p, Paint()..color = Colors.white);
      paintText(
        canvas,
        '${i + 1}',
        Offset(numX, y),
        size: 13,
        weight: FontWeight.w700,
        color: const Color(0xFF0B0B12),
        maxLines: 1,
      );
      paintText(
        canvas,
        '${pins[i]['place']}  ·  ${names['${pins[i]['region']}'] ?? ''}',
        Offset(rtl ? size.width - 46 : 46, y),
        size: 15,
        align: rtl ? TextAlign.right : TextAlign.left,
        weight: FontWeight.w600,
        maxWidth: size.width - 56,
        maxLines: 1,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
