import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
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
      summary: context.l10n.sciPlotSummary(
        scene.str('y_label'),
        scene.str('x_label'),
        pts
            .map(
              (p) =>
                  '${p['label'] == null ? '' : '${p['label']} '}(${fmtNum(p['x'])}, ${fmtNum(p['y'])})',
            )
            .join('; '),
      ),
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
    // Labels: try above, below, right, left of each marker; a label that would land on another
    // label, a marker or an axis number is skipped (first and last are always written; every point
    // is still in the Semantics text).
    final taken = <Rect>[
      for (var i = 0; i < n; i++) Rect.fromCircle(center: at(i), radius: 11),
      Rect.fromLTWH(
        plot.left - 4,
        plot.bottom + 4,
        plot.width + 8,
        20,
      ), // x numbers
      Rect.fromLTWH(
        0,
        plot.top - 4,
        plot.left - 2,
        plot.height + 8,
      ), // y numbers
    ];
    final labelAt = <int, Rect>{};
    final order = [0, n - 1, for (var i = 1; i < n - 1; i++) i];
    for (final i in order.toSet()) {
      final text = pts[i]['label'] == null
          ? '(${fmtNum(xs[i])}, ${fmtNum(ys[i])})'
          : '${pts[i]['label']}';
      final w = math.min(textWidth(text, 12) + 8, plot.width * 0.5);
      const h = 18.0;
      final c = at(i);
      final candidates = [
        Rect.fromLTWH(c.dx - w / 2, c.dy - 14 - h, w, h),
        Rect.fromLTWH(c.dx - w / 2, c.dy + 14, w, h),
        Rect.fromLTWH(c.dx + 14, c.dy - h / 2, w, h),
        Rect.fromLTWH(c.dx - 14 - w, c.dy - h / 2, w, h),
      ];
      final inside = Rect.fromLTWH(0, 0, size.width, size.height);
      Rect? pick;
      for (final r in candidates) {
        // shift sideways into the canvas first, then test for collisions
        final dx = r.left < inside.left + 2
            ? inside.left + 2 - r.left
            : r.right > inside.right - 2
            ? inside.right - 2 - r.right
            : 0.0;
        final q = r.shift(Offset(dx, 0));
        if (!taken.any((o) => o.overlaps(q))) {
          pick = q;
          break;
        }
      }
      if (pick == null && (i == 0 || i == n - 1)) pick = candidates.first;
      if (pick != null) {
        labelAt[i] = pick;
        taken.add(pick);
      }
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
      final r = labelAt[i];
      if (r == null) continue;
      paintText(
        canvas,
        pts[i]['label'] == null
            ? '(${fmtNum(xs[i])}, ${fmtNum(ys[i])})'
            : '${pts[i]['label']}',
        r.center,
        size: 12,
        maxWidth: r.width,
        maxLines: 1,
        chip: true,
        color: Colors.white.withValues(alpha: p),
      );
    }
  }
}
