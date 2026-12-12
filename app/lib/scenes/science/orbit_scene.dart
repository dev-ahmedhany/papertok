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
    final maxR = size.shortestSide * 0.3;
    canvas.drawCircle(c, 26 * t, Paint()..color = accent);
    paintText(
      canvas,
      center,
      c + Offset(0, 44),
      size: 14,
      maxWidth: size.width * 0.4,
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
      // the label sits on the outside of its ring, away from the centre
      final out = Offset(math.cos(angle), math.sin(angle));
      paintText(
        canvas,
        labels[i],
        at + out * 30,
        size: 13,
        maxWidth: size.width * 0.3,
        color: Colors.white.withValues(alpha: part(t, 0.5, 0.9)),
      );
    }
  }
}
