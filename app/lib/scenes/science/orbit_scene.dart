import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// A centre body with up to 4 orbiters on rings. Each orbiter has its own marker SHAPE and its name
/// (and period, when the abstract gives one) is written next to it.
class OrbitScene extends SceneBase {
  const OrbitScene({super.key, required super.scene, required super.accent});

  static const shapes = ['accent', 'positive', 'neutral', 'muted'];

  @override
  Widget build(BuildContext context) {
    final orbiters = objs(scene, 'orbiters');
    final unit = scene.str('unit');
    String label(Map<String, dynamic> o) =>
        '${o['name']}${o['period'] == null ? '' : ' · ${fmtNum(o['period'])}${unit.isEmpty ? '' : ' $unit'}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.0,
      loop: true,
      summary:
          '${scene.str('center')} with ${orbiters.length} orbiting: ${orbiters.map(label).join(', ')}',
      painter: (t, loop) => _OrbitPainter(
        t,
        loop,
        accent,
        scene.str('center'),
        [for (final o in orbiters) label(o)],
      ),
    );
  }
}

class _OrbitPainter extends SciencePainter {
  _OrbitPainter(super.t, super.loop, super.accent, this.center, this.labels);
  final String center;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.shortestSide * 0.27;
    canvas.drawCircle(c, 26 * t, Paint()..color = accent);
    // the centre's name sits under the orbits (they would run through it), joined by a thin line
    final nameAt = Offset(c.dx, math.min(c.dy + maxR + 30, size.height - 12));
    canvas.drawLine(
      c + const Offset(0, 26),
      nameAt - const Offset(0, 10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4 * t)
        ..strokeWidth = 1.5,
    );
    final nameRect = Rect.fromCenter(
      center: nameAt,
      width: math.min(size.width * 0.6, textWidth(center, 14)) + 16,
      height: 24,
    );
    paintText(
      canvas,
      center,
      nameAt,
      size: 14,
      maxWidth: size.width * 0.6,
      chip: true,
      color: Colors.white.withValues(alpha: t),
    );
    final n = labels.length;
    for (var i = 0; i < n; i++) {
      final r = maxR * (0.4 + 0.6 * (i + 1) / n) * part(t, 0.0, 0.5);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: 0.28),
      );
      // inner orbiters go round faster
      final angle = -math.pi / 2 + 2 * math.pi * (loop * (n - i) + i * 0.27);
      final at = c + Offset(math.cos(angle), math.sin(angle)) * r;
      final role = OrbitScene.shapes[i % 4];
      drawMark(
        canvas,
        at,
        11 * part(t, 0.3, 0.7),
        role,
        Paint()..color = Colors.white,
      );
      drawMark(
        canvas,
        at,
        6 * part(t, 0.3, 0.7),
        role,
        Paint()..color = accent,
      );
      // the label sits outside the marker, away from the centre, and never leaves the canvas
      final out = Offset(math.cos(angle), math.sin(angle));
      final limit = size.width * 0.45;
      final need = labels[i]
          .split(' ')
          .map((w) => textWidth(w, 13) + 4)
          .reduce(math.max);
      final room = out.dx < -0.3
          ? at.dx - 18
          : out.dx > 0.3
          ? size.width - at.dx - 18
          : limit;
      // no room beside the marker: put the label above / below it
      final sideways = out.dx.abs() <= 0.3 || room >= need;
      var dir = sideways ? out : Offset(0, out.dy < 0 ? -1 : 1);
      final w = math.min(
        sideways && out.dx.abs() > 0.3 ? math.min(room, limit) : limit,
        textWidth(labels[i], 13),
      );
      Rect guess(Offset d) => Rect.fromCenter(
        center: at + d * 16 + Offset(d.dx * w / 2, d.dy * 9),
        width: w,
        height: 18,
      );
      // never print over the centre's name: put the label on the other side of its marker
      if (guess(dir).overlaps(nameRect)) {
        dir = Offset(-dir.dx, -dir.dy);
      }
      paintText(
        canvas,
        labels[i],
        at,
        away: dir,
        gap: 16,
        size: 13,
        maxLines: 4,
        maxWidth: sideways && out.dx.abs() > 0.3
            ? math.min(room, limit)
            : limit,
        within: Offset.zero & size,
        color: Colors.white.withValues(alpha: part(t, 0.5, 0.9)),
      );
    }
  }
}
