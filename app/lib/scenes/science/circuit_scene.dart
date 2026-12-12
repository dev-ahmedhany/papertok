import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// 2-5 parts in a series loop. Each part has its own drawn symbol and a written label (with its value),
/// and a few dots travel round the loop to show current flowing.
class CircuitScene extends SceneBase {
  const CircuitScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final parts = objs(scene, 'parts');
    String label(Map<String, dynamic> p) =>
        '${p['label']}${p['value'] == null ? '' : ' ${fmtNum(p['value'])}${p['unit'] == null ? '' : ' ${p['unit']}'}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.25,
      loop: true,
      summary:
          'Series circuit of ${parts.length} parts: ${parts.map((p) => '${p['kind']} ${label(p)}').join(', ')}',
      painter: (t, loop) => _CircuitPainter(
        t,
        loop,
        accent,
        [for (final p in parts) '${p['kind']}'],
        [for (final p in parts) label(p)],
      ),
    );
  }
}

class _CircuitPainter extends SciencePainter {
  _CircuitPainter(super.t, super.loop, super.accent, this.kinds, this.labels);
  final List<String> kinds, labels;

  void _symbol(Canvas canvas, String kind, Offset at, Paint p) {
    switch (kind) {
      case 'resistor':
        final path = Path()..moveTo(at.dx - 24, at.dy);
        for (var i = 0; i < 6; i++) {
          path.lineTo(at.dx - 24 + 8 * (i + 0.5), at.dy + (i.isEven ? -9 : 9));
        }
        path.lineTo(at.dx + 24, at.dy);
        canvas.drawPath(path, p..style = PaintingStyle.stroke);
      case 'capacitor':
        canvas.drawLine(
          at + const Offset(-4, -16),
          at + const Offset(-4, 16),
          p,
        );
        canvas.drawLine(at + const Offset(4, -16), at + const Offset(4, 16), p);
      case 'inductor':
        for (var i = 0; i < 4; i++) {
          canvas.drawArc(
            Rect.fromCenter(
              center: at + Offset(-18 + 12.0 * i + 6, 0),
              width: 12,
              height: 14,
            ),
            math.pi,
            math.pi,
            false,
            p,
          );
        }
      case 'battery':
        canvas.drawLine(
          at + const Offset(-6, -16),
          at + const Offset(-6, 16),
          p,
        );
        canvas.drawLine(at + const Offset(6, -9), at + const Offset(6, 9), p);
        paintText(
          canvas,
          '+',
          at + const Offset(-16, -18),
          size: 14,
          maxLines: 1,
        );
      case 'led':
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 9, at.dy - 12)
            ..lineTo(at.dx - 9, at.dy + 12)
            ..lineTo(at.dx + 9, at.dy)
            ..close(),
          p,
        );
        canvas.drawLine(at + const Offset(9, -12), at + const Offset(9, 12), p);
        canvas.drawLine(
          at + const Offset(2, -17),
          at + const Offset(10, -25),
          p,
        );
      case 'switch':
        canvas.drawLine(
          at + const Offset(-16, 0),
          at + const Offset(12, -14),
          p,
        );
        canvas.drawCircle(at + const Offset(-16, 0), 3, p);
        canvas.drawCircle(at + const Offset(16, 0), 3, p);
      case 'ground':
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(
            at + Offset(-14 + 5.0 * i, 6 * i.toDouble()),
            at + Offset(14 - 5.0 * i, 6 * i.toDouble()),
            p,
          );
        }
      default: // opamp
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 16, at.dy - 18)
            ..lineTo(at.dx - 16, at.dy + 18)
            ..lineTo(at.dx + 18, at.dy)
            ..close(),
          p,
        );
        paintText(canvas, '+', at + const Offset(-9, 8), size: 13, maxLines: 1);
        paintText(
          canvas,
          '−',
          at + const Offset(-9, -8),
          size: 13,
          maxLines: 1,
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = kinds.length;
    if (n == 0) return;
    final loopRect = Rect.fromLTRB(30, 34, size.width - 30, size.height - 46);
    final wire = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(loopRect, const Radius.circular(16)),
      wire,
    );
    // points around the loop, 0..1 starting top-left, clockwise; parts sit on the 4 sides in order
    Offset at(double f) {
      final per = loopRect.width * 2 + loopRect.height * 2;
      var d = (f % 1.0) * per;
      if (d < loopRect.width) return loopRect.topLeft + Offset(d, 0);
      d -= loopRect.width;
      if (d < loopRect.height) return loopRect.topRight + Offset(0, d);
      d -= loopRect.height;
      if (d < loopRect.width) return loopRect.bottomRight - Offset(d, 0);
      d -= loopRect.width;
      return loopRect.bottomLeft - Offset(0, d);
    }

    final stroke = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < n; i++) {
      final p = part(t, 0.1 * i, 0.5 + 0.1 * i);
      final f = (i + 0.5) / n;
      final pos = at(f);
      // blank the wire under the symbol
      canvas.drawRect(
        Rect.fromCenter(center: pos, width: 56 * p, height: 40 * p),
        Paint()..color = const Color(0xFF0B0B12),
      );
      if (p > 0.1) {
        _symbol(
          canvas,
          kinds[i],
          pos,
          stroke..color = accent.withValues(alpha: p),
        );
      }
      final up =
          pos.dy <= loopRect.top + 1 ||
          (pos.dx < loopRect.center.dx && pos.dy < loopRect.center.dy);
      final onRight = pos.dx >= loopRect.right - 1;
      final onLeft = pos.dx <= loopRect.left + 1;
      final off = onRight
          ? const Offset(-2, 0)
          : (onLeft ? const Offset(2, 0) : Offset(0, up ? -30 : 34));
      final lp = onRight || onLeft
          ? pos + Offset(onRight ? -84 : 84, 0)
          : pos + off;
      paintText(
        canvas,
        labels[i],
        lp,
        size: 13,
        weight: FontWeight.w700,
        maxWidth: size.width * 0.32,
        color: Colors.white.withValues(alpha: p),
      );
    }
    if (t > 0.8) {
      for (var k = 0; k < 6; k++) {
        canvas.drawCircle(at(loop + k / 6), 4, Paint()..color = Colors.white);
      }
    }
  }
}
