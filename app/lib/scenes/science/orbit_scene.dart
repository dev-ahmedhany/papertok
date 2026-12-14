import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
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
    String period(Map<String, dynamic> o) => o['period'] == null
        ? ''
        : '${fmtNum(o['period'])}${unit.isEmpty ? '' : ' $unit'}';
    String label(Map<String, dynamic> o) =>
        '${o['name']}${o['period'] == null ? '' : ' · ${period(o)}'}';
    // on the canvas the period goes on a second line: shorter labels collide less
    String shown(Map<String, dynamic> o) =>
        o['period'] == null ? '${o['name']}' : '${o['name']}\n${period(o)}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 0.92,
      loop: true,
      summary: context.l10n.sciOrbitSummary(
        orbiters.length,
        scene.str('center'),
        orbiters.map(label).join(', '),
      ),
      painter: (t, loop) => _OrbitPainter(
        t,
        loop,
        accent,
        scene.str('center'),
        [for (final o in orbiters) shown(o)],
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
    final nameAt = Offset(c.dx, math.min(c.dy + maxR + 50, size.height - 14));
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
    // rectangles labels must stay off: the centre's name and every marker
    final taken = <Rect>[nameRect];
    for (var i = 0; i < n; i++) {
      final r = maxR * (0.4 + 0.6 * (i + 1) / n) * part(t, 0.0, 0.5);
      final a = -math.pi / 2 + 2 * math.pi * (loop * (n - i) + i * 0.27);
      taken.add(
        Rect.fromCircle(
          center: c + Offset(math.cos(a), math.sin(a)) * r,
          radius: 13,
        ),
      );
    }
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
      // the label sits outside the marker, away from the centre; paintText moves it off every
      // marker, the centre's name and the labels already placed
      final out = Offset(math.cos(angle), math.sin(angle));
      final limit = size.width * 0.34;
      paintText(
        canvas,
        labels[i],
        at,
        away: out,
        gap: 16,
        size: 13,
        maxLines: 3,
        maxWidth: limit,
        within: Offset.zero & size,
        avoid: taken,
        color: Colors.white.withValues(alpha: part(t, 0.5, 0.9)),
      );
    }
  }
}
