import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A plain shape with its measures written beside it (name = value unit). The numbers are text, so
/// nothing depends on colour.
class GeometryScene extends SceneBase {
  const GeometryScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final shape = scene.str('shape');
    final ms = objs(scene, 'measures');
    String line(Map<String, dynamic> m) =>
        '${m['name']} = ${fmtNum(m['value'])}${m['unit'] == null ? '' : ' ${m['unit']}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.15,
      summary: context.l10n.sciGeometrySummary(
        shapeName(context.l10n, shape),
        ms.map(line).join(', '),
      ),
      painter: (t, loop) =>
          _GeoPainter(t, loop, accent, shape, [for (final m in ms) line(m)]),
    );
  }
}

/// What a screen reader calls the shape (unknown shapes are read as written).
String shapeName(AppLocalizations l, String shape) => switch (shape) {
  'triangle' => l.sciShapeTriangle,
  'rectangle' => l.sciShapeRectangle,
  'circle' => l.sciShapeCircle,
  'pentagon' => l.sciShapePentagon,
  'hexagon' => l.sciShapeHexagon,
  'cube' => l.sciShapeCube,
  _ => shape.replaceAll('_', ' '),
};

class _GeoPainter extends SciencePainter {
  _GeoPainter(super.t, super.loop, super.accent, this.shape, this.lines);
  final String shape;
  final List<String> lines;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromLTWH(20, 12, size.width - 40, size.height * 0.6);
    final c = box.center;
    final r = math.min(box.width, box.height) * 0.46;
    final fill = Paint()..color = accent.withValues(alpha: 0.2 * t);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..color = accent;
    Path poly(int n, [double rot = -math.pi / 2]) {
      final p = Path();
      for (var i = 0; i < n; i++) {
        final a = rot + 2 * math.pi * i / n;
        final pt = c + Offset(math.cos(a), math.sin(a)) * r * t;
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      return p..close();
    }

    switch (shape) {
      case 'circle':
        canvas.drawCircle(c, r * t, fill);
        canvas.drawCircle(c, r * t, stroke);
        canvas.drawLine(c, c + Offset(r * t, 0), stroke..strokeWidth = 3);
        canvas.drawCircle(c, 5, Paint()..color = Colors.white);
      case 'rectangle':
        final rect = Rect.fromCenter(
          center: c,
          width: r * 2 * t,
          height: r * 1.2 * t,
        );
        canvas.drawRect(rect, fill);
        canvas.drawRect(rect, stroke);
      case 'pentagon':
        canvas.drawPath(poly(5), fill);
        canvas.drawPath(poly(5), stroke);
      case 'hexagon':
        canvas.drawPath(poly(6, 0), fill);
        canvas.drawPath(poly(6, 0), stroke);
      case 'cube':
        final s = r * 1.1 * t, d = s * 0.35;
        final front = Rect.fromLTWH(
          c.dx - s / 2 - d / 2,
          c.dy - s / 2 + d / 2,
          s,
          s,
        );
        final back = front.shift(Offset(d, -d));
        canvas.drawRect(back, stroke..strokeWidth = 2.5);
        for (final e in [
          [front.topLeft, back.topLeft],
          [front.topRight, back.topRight],
          [front.bottomLeft, back.bottomLeft],
          [front.bottomRight, back.bottomRight],
        ]) {
          canvas.drawLine(e[0], e[1], stroke);
        }
        canvas.drawRect(front, fill);
        canvas.drawRect(front, stroke..strokeWidth = 4);
      default:
        canvas.drawPath(poly(3), fill);
        canvas.drawPath(poly(3), stroke);
    }
    final n = lines.length;
    for (var i = 0; i < n; i++) {
      final p = part(t, 0.4 + 0.15 * i, 0.8 + 0.15 * i);
      paintText(
        canvas,
        lines[i],
        Offset(size.width / 2, size.height * 0.72 + i * 30),
        size: 19,
        weight: FontWeight.w700,
        maxWidth: size.width - 30,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
