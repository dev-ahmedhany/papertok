import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// A small scatter or line plot with labelled axes and a few labelled points. The axis ends show
/// the smallest and largest values, and every labelled point also writes its own (x, y).
class CoordPlotScene extends SceneBase {
  const CoordPlotScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final pts = objs(scene, 'points');
    final connect = scene.data['connect'] == true;
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.2,
      summary:
          '${scene.str('y_label')} against ${scene.str('x_label')}: ${pts.map((p) => '${p['label'] == null ? '' : '${p['label']} '}(${fmtNum(p['x'])}, ${fmtNum(p['y'])})').join('; ')}',
      painter: (t, loop) => _PlotPainter(
        t,
        loop,
        accent,
        pts,
        connect,
        scene.str('x_label'),
        scene.str('y_label'),
      ),
    );
  }
}

class _PlotPainter extends SciencePainter {
  _PlotPainter(
    super.t,
    super.loop,
    super.accent,
    this.pts,
    this.connect,
    this.xl,
    this.yl,
  );
  final List<Map<String, dynamic>> pts;
  final bool connect;
  final String xl, yl;

  @override
  void paint(Canvas canvas, Size size) {
    if (pts.isEmpty) return;
    final xs = [for (final p in pts) numOf(p['x']) ?? 0.0],
        ys = [for (final p in pts) numOf(p['y']) ?? 0.0];
    double lo(List<double> v) => v.reduce((a, b) => a < b ? a : b);
    double hi(List<double> v) => v.reduce((a, b) => a > b ? a : b);
    final x0 = lo(xs), x1 = hi(xs), y0 = lo(ys), y1 = hi(ys);
    final plot = Rect.fromLTRB(52, 16, size.width - 22, size.height - 46);
    Offset at(int i) => Offset(
      plot.left +
          18 +
          (plot.width - 36) * (x1 == x0 ? 0.5 : (xs[i] - x0) / (x1 - x0)),
      plot.bottom -
          18 -
          (plot.height - 36) * (y1 == y0 ? 0.5 : (ys[i] - y0) / (y1 - y0)),
    );
    final axis = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 2;
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axis);
    canvas.drawLine(plot.bottomLeft, plot.topLeft, axis);
    paintText(
      canvas,
      xl,
      Offset(plot.center.dx, size.height - 12),
      size: 14,
      maxWidth: plot.width,
      color: Colors.white.withValues(alpha: 0.85),
    );
    paintText(
      canvas,
      fmtNum(x0),
      Offset(plot.left + 18, plot.bottom + 14),
      size: 12,
      color: Colors.white.withValues(alpha: 0.7),
    );
    paintText(
      canvas,
      fmtNum(x1),
      Offset(plot.right - 18, plot.bottom + 14),
      size: 12,
      color: Colors.white.withValues(alpha: 0.7),
    );
    paintText(
      canvas,
      fmtNum(y0),
      Offset(plot.left - 22, plot.bottom - 18),
      size: 12,
      color: Colors.white.withValues(alpha: 0.7),
      maxWidth: 40,
    );
    paintText(
      canvas,
      fmtNum(y1),
      Offset(plot.left - 22, plot.top + 18),
      size: 12,
      color: Colors.white.withValues(alpha: 0.7),
      maxWidth: 40,
    );
    canvas.save();
    canvas.translate(10, plot.center.dy);
    canvas.rotate(-1.5708);
    paintText(
      canvas,
      yl,
      Offset.zero,
      size: 14,
      maxWidth: plot.height,
      color: Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
    final n = pts.length;
    if (connect && n > 1) {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i < n; i++) {
        final seg = part(t, (i - 1) / n, i / n);
        path.lineTo(
          Offset.lerp(at(i - 1), at(i), seg)!.dx,
          Offset.lerp(at(i - 1), at(i), seg)!.dy,
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = accent.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    for (var i = 0; i < n; i++) {
      final p = part(t, i / n * 0.7, i / n * 0.7 + 0.3);
      final c = at(i);
      canvas.drawCircle(c, 8 * p, Paint()..color = accent);
      canvas.drawCircle(
        c,
        8 * p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white,
      );
      final text = pts[i]['label'] == null
          ? '(${fmtNum(xs[i])}, ${fmtNum(ys[i])})'
          : '${pts[i]['label']}';
      final above = i != 0;
      paintText(
        canvas,
        text,
        c + Offset(0, above ? -22 : 24),
        size: 12,
        maxWidth: plot.width * 0.45,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
