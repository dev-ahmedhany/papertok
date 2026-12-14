import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// Nodes on a ring joined by edges. Each node role has its own shape and its label is always drawn.
class NetworkScene extends SceneBase {
  const NetworkScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final nodes = objs(scene, 'nodes');
    final edges = objs(scene, 'edges');
    final labels = [for (final n in nodes) '${n['label']}'];
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 0.95,
      loop: true,
      summary:
          '${context.l10n.sciNetworkNodes(nodes.length, labels.join(', '))}. ${context.l10n.sciNetworkLinks(edges.length, edges.map((e) => context.l10n.sciNetworkLink('${e['from']}', '${e['to']}')).join('; '))}',
      painter: (t, loop) => _NetworkPainter(t, loop, accent, nodes, edges),
    );
  }
}

class _NetworkPainter extends SciencePainter {
  _NetworkPainter(super.t, super.loop, super.accent, this.nodes, this.edges);
  final List<Map<String, dynamic>> nodes;
  final List<Map<String, dynamic>> edges;

  @override
  void paint(Canvas canvas, Size size) {
    final n = nodes.length;
    if (n == 0) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.3;
    Offset pos(int i) => n == 1
        ? c
        : c +
              Offset(
                    math.cos(-math.pi / 2 + 2 * math.pi * i / n),
                    math.sin(-math.pi / 2 + 2 * math.pi * i / n),
                  ) *
                  r;
    final index = {for (var i = 0; i < n; i++) '${nodes[i]['label']}': i};
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final pulse = Paint()..color = accent;
    var k = 0;
    for (final e in edges) {
      final a = index['${e['from']}'], b = index['${e['to']}'];
      if (a == null || b == null) continue;
      final p = part(t, 0.15 + 0.04 * k, 0.6 + 0.04 * k);
      final pa = pos(a), pb = pos(b);
      canvas.drawLine(pa, Offset.lerp(pa, pb, p)!, line);
      if (p >= 1) {
        // a small packet travels along the link (loop), a different phase per link
        final f = (loop + k * 0.17) % 1.0;
        canvas.drawCircle(Offset.lerp(pa, pb, f)!, 3.2, pulse);
      }
      k++;
    }
    final taken = [
      for (var i = 0; i < n; i++) Rect.fromCircle(center: pos(i), radius: 22),
    ];
    for (var i = 0; i < n; i++) {
      final role = '${nodes[i]['role'] ?? 'accent'}';
      final p = part(t, 0.05 + 0.05 * i, 0.4 + 0.05 * i);
      final at = pos(i);
      final color = roleColor(role, accent);
      canvas.drawCircle(
        at,
        24 * p,
        Paint()..color = color.withValues(alpha: 0.18),
      );
      drawMark(canvas, at, 13 * p, role, Paint()..color = color);
      final out = n == 1 ? const Offset(0, 1) : (at - c) / (at - c).distance;
      // the label sits outside the marker, on the free side, and never leaves the canvas; when
      // there is no room beside the marker it goes above / below it instead
      final text = '${nodes[i]['label']}';
      final limit = size.width * 0.4;
      final need = text
          .split(' ')
          .map((w) => textWidth(w, 14) + 4)
          .reduce(math.max);
      final room = out.dx < -0.3
          ? at.dx - 30
          : out.dx > 0.3
          ? size.width - at.dx - 30
          : limit;
      final sideways = out.dx.abs() > 0.3 && room >= need;
      paintText(
        canvas,
        text,
        at,
        away: sideways || out.dx.abs() <= 0.3
            ? out
            : Offset(0, out.dy < 0 ? -1 : 1),
        gap: 28,
        size: 14,
        maxWidth: sideways ? math.max(need, math.min(room, limit)) : limit,
        within: Offset.zero & size,
        avoid: taken,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
