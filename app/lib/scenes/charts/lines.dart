import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../fit_text.dart';
import '../scene_common.dart';
import 'charts_common.dart';

/// Draws [pts] as a line that grows with [t] (0..1).
void _growingLine(Canvas canvas, List<Offset> pts, double t, Paint paint) {
  if (pts.length < 2) return;
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final p in pts.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  for (final m in path.computeMetrics()) {
    canvas.drawPath(m.extractPath(0, m.length * t), paint);
  }
}

/// A value over 3-8 steps: a line with a dot and the value at every step, the steps named below.
class LineScene extends SceneBase {
  const LineScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final points = objects(scene, 'points');
    final unit = scene.str('unit');
    final xLabel = scene.str('x_label');
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: points
          .map((p) => '${field(p, 'x')} ${valueText(p['y'], unit)}')
          .join(', '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 250,
              width: double.infinity,
              child: CustomPaint(
                painter: _LinePainter(
                  points: points,
                  accent: accent,
                  t: t,
                  scaler: scaler,
                ),
              ),
            ),
            if (xLabel.isNotEmpty || unit.isNotEmpty) ...[
              const SizedBox(height: 10),
              FitText(
                [
                  if (xLabel.isNotEmpty) context.l10n.chartAcross(xLabel),
                  if (unit.isNotEmpty) context.l10n.chartValuesIn(unit),
                ].join(' · '),
                style: labelStyle(12, 0.8),
                maxLines: 2,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.points,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final List<Map<String, dynamic>> points;
  final Color accent;
  final double t;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final ys = [for (final p in points) dbl(p['y'])];
    final lo = math.min(0.0, ys.reduce(math.min)), hi = ys.reduce(math.max);
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    final xStyle = labelStyle(12, 0.85), yStyle = valueStyle(12);
    final top = lineHeight(yStyle, scaler) + 14;
    final bottom = lineHeight(xStyle, scaler) + 12;
    const side = 16.0;
    final w = size.width - side * 2, h = size.height - top - bottom;
    final slot = w / (points.length - 1);
    // when the labels are wider than their slot, show every n-th (the last one always)
    final n = points.length;
    final xStep = thinStep(
      points
          .map((p) => textWidth(field(p, 'x'), xStyle, scaler))
          .reduce(math.max),
      slot,
    );
    final yStep = thinStep(
      points
          .map((p) => textWidth(fmt(p['y']), yStyle, scaler))
          .reduce(math.max),
      slot,
    );
    Offset at(int i) =>
        Offset(side + slot * i, top + h * (1 - (ys[i] - lo) / span));
    canvas.drawLine(
      Offset(side, top + h),
      Offset(size.width - side, top + h),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 1.5,
    );
    final pts = [for (var i = 0; i < points.length; i++) at(i)];
    final area = Path()..moveTo(pts.first.dx, top + h);
    for (final p in pts) {
      area.lineTo(p.dx, p.dy);
    }
    area.lineTo(pts.last.dx, top + h);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    canvas.drawPath(
      area..close(),
      Paint()..color = accent.withValues(alpha: 0.12),
    );
    canvas.restore();
    _growingLine(
      canvas,
      pts,
      t,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < pts.length; i++) {
      final shown = t >= i / (points.length - 1) - 0.001;
      if (!shown) continue;
      final last = i == pts.length - 1;
      canvas.drawCircle(
        pts[i],
        last ? 8 : 6,
        Paint()..color = last ? accent : inkBlack,
      );
      canvas.drawCircle(
        pts[i],
        last ? 8 : 6,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      if (showLabel(i, n, yStep)) {
        drawText(
          canvas,
          fmt(points[i]['y']),
          pts[i] + const Offset(0, -12),
          yStyle,
          anchor: Alignment.bottomCenter,
          maxWidth: slot * yStep * 1.4,
          scaler: scaler,
        );
      }
      if (showLabel(i, n, xStep)) {
        // the first and last labels are kept inside the chart edges
        final half = math.min(
          slot * xStep * 0.5 - 2,
          math.min(pts[i].dx, size.width - pts[i].dx),
        );
        drawText(
          canvas,
          field(points[i], 'x'),
          Offset(pts[i].dx, top + h + 10),
          xStyle,
          anchor: Alignment.topCenter,
          maxWidth: math.max(24, half * 2),
          scaler: scaler,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => true;
}

/// A headline number with a small trend line and a ▲ / ▼ for where it went.
class SparklineScene extends SceneBase {
  const SparklineScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final pts = numbers(scene.data['points']);
    final unit = scene.str('unit');
    final first = pts.isEmpty ? 0.0 : pts.first, last = dbl(scene.data['last']);
    final glyph = arrowFor(first, pts.isEmpty ? last : pts.last);
    final l = context.l10n;
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: l.chartSparklineSummary(
        glyph,
        valueText(scene.data['last'], unit),
        fmt(first),
        pts.map(fmt).join(', '),
      ),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: FitText(
                    valueText(scene.data['last'], unit),
                    style: display(64, color: readable(accent)),
                    maxLines: 2,
                  ),
                ),
                const SizedBox(width: 12),
                arrowIcon(glyph, 30, accent),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 100,
              width: double.infinity,
              child: CustomPaint(
                painter: _SparkPainter(points: pts, accent: accent, t: t),
              ),
            ),
            const SizedBox(height: 6),
            // under the line, which always runs left to right: "start" stays under its left end
            Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FitText(
                    l.chartSparkStart(fmt(first)),
                    style: labelStyle(13, 0.9),
                    textAlign: TextAlign.left,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FitText(
                    l.chartSparkNow(fmt(pts.isEmpty ? last : pts.last)),
                    style: labelStyle(13, 0.9),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.points, required this.accent, required this.t});
  final List<double> points;
  final Color accent;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final lo = points.reduce(math.min), hi = points.reduce(math.max);
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    final pts = [
      for (var i = 0; i < points.length; i++)
        Offset(
          8 + (size.width - 16) * i / (points.length - 1),
          8 + (size.height - 16) * (1 - (points[i] - lo) / span),
        ),
    ];
    _growingLine(
      canvas,
      pts,
      t,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(pts.first, 6, Paint()..color = inkBlack);
    canvas.drawCircle(
      pts.first,
      6,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    if (t >= 1) {
      canvas.drawCircle(pts.last, 8, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter o) => true;
}

/// Points on two named axes. Labelled points carry their name; the axes carry their names.
class ScatterScene extends SceneBase {
  const ScatterScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final points = objects(scene, 'points');
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n.chartScatterSummary(
        scene.str('y_label'),
        scene.str('x_label'),
        points
            .map(
              (p) =>
                  '${p['label'] == null ? '' : '${p['label']} '}(${fmt(p['x'])}, ${fmt(p['y'])})',
            )
            .join(', '),
      ),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 260,
              width: double.infinity,
              child: CustomPaint(
                painter: _ScatterPainter(
                  points: points,
                  xLabel: scene.str('x_label'),
                  yLabel: scene.str('y_label'),
                  accent: accent,
                  t: t,
                  scaler: scaler,
                ),
              ),
            ),
            if (points.any((p) => p['label'] == null)) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: inkBlack,
                      border: Border.all(color: accent, width: 2.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FitText(
                      context.l10n.chartHollowDot,
                      style: labelStyle(12, 0.9),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScatterPainter extends CustomPainter {
  _ScatterPainter({
    required this.points,
    required this.xLabel,
    required this.yLabel,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final List<Map<String, dynamic>> points;
  final String xLabel, yLabel;
  final Color accent;
  final double t;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final axisStyle = labelStyle(12, 0.85), nameStyle = valueStyle(13);
    final bottom = lineHeight(axisStyle, scaler) + 14;
    final left = lineHeight(axisStyle, scaler) + 14;
    const pad = 14.0;
    final plot = Rect.fromLTRB(
      left,
      pad,
      size.width - pad,
      size.height - bottom,
    );
    final axis = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1.8;
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axis);
    canvas.drawLine(plot.bottomLeft, plot.topLeft, axis);
    // the axes run left to right and up: the arrow stays at the label's right end in every language
    drawText(
      canvas,
      '$xLabel →',
      Offset(plot.center.dx, size.height - 2),
      axisStyle,
      anchor: Alignment.bottomCenter,
      maxWidth: plot.width,
      scaler: scaler,
      direction: TextDirection.ltr,
    );
    canvas.save();
    canvas.translate(2, plot.center.dy);
    canvas.rotate(-math.pi / 2);
    drawText(
      canvas,
      '$yLabel →',
      Offset.zero,
      axisStyle,
      anchor: Alignment.topCenter,
      maxWidth: plot.height,
      scaler: scaler,
      direction: TextDirection.ltr,
    );
    canvas.restore();
    if (points.isEmpty) return;
    final xs = [for (final p in points) dbl(p['x'])],
        ys = [for (final p in points) dbl(p['y'])];
    final x0 = math.min(0.0, xs.reduce(math.min)), x1 = xs.reduce(math.max);
    final y0 = math.min(0.0, ys.reduce(math.min)), y1 = ys.reduce(math.max);
    final sx = x1 - x0 == 0 ? 1.0 : x1 - x0, sy = y1 - y0 == 0 ? 1.0 : y1 - y0;
    final centers = [
      for (var i = 0; i < points.length; i++)
        Offset(
          plot.left + 14 + (plot.width - 28) * (xs[i] - x0) / sx,
          plot.bottom - 14 - (plot.height - 28) * (ys[i] - y0) / sy,
        ),
    ];
    // Greedy placement over 8 spots around the dot (right, left, above, below, then the diagonals): the
    // first spot (pulled back inside the plot) that touches no dot and no earlier label wins. A label
    // that has no free spot is dropped, never printed over a dot or another label (it stays in the
    // screen-reader summary). Labels are placed longest first, so the hardest fit first.
    final taken = <Rect>[
      for (final c in centers) Rect.fromCircle(center: c, radius: 11),
    ];
    final labelRects = <int, Rect>{};
    final labelPaints = <int, FitLabel>{};
    final order =
        [
          for (var i = 0; i < points.length; i++)
            if (points[i]['label'] != null) i,
        ]..sort(
          (a, b) => field(
            points[b],
            'label',
          ).length.compareTo(field(points[a], 'label').length),
        );
    final inside = plot.deflate(3);
    Rect pullInside(Rect r) => r.shift(
      Offset(
        math.max(0.0, inside.left - r.left) +
            math.min(0.0, inside.right - r.right),
        math.max(0.0, inside.top - r.top) +
            math.min(0.0, inside.bottom - r.bottom),
      ),
    );
    for (final i in order) {
      final c = centers[i];
      final own = Rect.fromCircle(center: c, radius: 9);
      // full width first; narrower (ellipsized) versions when the full one has no free spot
      search:
      for (final f in const [1.0, 0.6, 0.35]) {
        final l = FitLabel(
          field(points[i], 'label'),
          nameStyle,
          math.min(110, plot.width * 0.4) * f,
          scaler,
          maxLines: f == 1.0 ? 2 : 1,
        );
        final w = l.size.width, h = l.size.height;
        const d = 13.0;
        final options = [
          Rect.fromLTWH(c.dx + d, c.dy - h / 2, w, h),
          Rect.fromLTWH(c.dx - d - w, c.dy - h / 2, w, h),
          Rect.fromLTWH(c.dx - w / 2, c.dy - d - h, w, h),
          Rect.fromLTWH(c.dx - w / 2, c.dy + d, w, h),
          Rect.fromLTWH(c.dx + d * 0.6, c.dy - d * 0.6 - h, w, h),
          Rect.fromLTWH(c.dx - d * 0.6 - w, c.dy - d * 0.6 - h, w, h),
          Rect.fromLTWH(c.dx + d * 0.6, c.dy + d * 0.6, w, h),
          Rect.fromLTWH(c.dx - d * 0.6 - w, c.dy + d * 0.6, w, h),
        ];
        for (final o in options.map(pullInside)) {
          final clear =
              !o.inflate(1).overlaps(own) &&
              !taken.indexed.any(
                (e) => e.$1 != i && e.$2.inflate(1).overlaps(o),
              );
          if (clear) {
            labelRects[i] = o;
            labelPaints[i] = l;
            taken.add(o);
            break search;
          }
        }
      }
    }
    for (var i = 0; i < points.length; i++) {
      final k = stagger(t, i, points.length);
      if (k <= 0) continue;
      final c = centers[i];
      final labelled = points[i]['label'] != null;
      canvas.drawCircle(
        c,
        9 * k,
        Paint()..color = labelled ? accent : inkBlack,
      );
      canvas.drawCircle(
        c,
        9 * k,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      if (labelRects.containsKey(i) && k >= 1) {
        labelPaints[i]!.paint(canvas, labelRects[i]!.topLeft);
      }
    }
  }

  @override
  bool shouldRepaint(_ScatterPainter o) => true;
}

/// Events down a vertical line: when, what, and an optional number.
class TimelineChartScene extends SceneBase {
  const TimelineChartScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final events = objects(scene, 'events');
    return ChartFrame(
      scene: scene,
      accent: accent,
      dense: events.length > 4,
      summary: events
          .map(
            (e) =>
                '${field(e, 'when')}: ${field(e, 'label')}${e['value'] == null ? '' : ' ${fmt(e['value'])}'}',
          )
          .join('; '),
      child: ChartAnim(
        // IntrinsicHeight cannot hold a FitText (LayoutBuilder): the sizes are fitted here, from the
        // width the text column will get (rail 30 + gap 10)
        builder: (context, t) => LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth - 40;
            final whenStyle = body(
              12,
              color: readable(accent),
              weight: FontWeight.w800,
            ).copyWith(letterSpacing: 1.1);
            final labelS = fitStyle(
              context,
              [for (final e in events) glueUnits(field(e, 'label'))],
              labelStyle(17, 1),
              w,
            );
            final valueS = fitStyle(
              context,
              [for (final e in events) fmt(e['value'])],
              display(24),
              w,
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < events.length; i++)
                  Opacity(
                    opacity: stagger(t, i, events.length),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 30,
                            child: CustomPaint(
                              painter: _RailPainter(
                                first: i == 0,
                                last: i == events.length - 1,
                                accent: accent,
                                filled: i == events.length - 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: events.length > 4 ? 10 : 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    glueUnits(
                                      field(events[i], 'when').toUpperCase(),
                                    ),
                                    style: whenStyle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    glueUnits(field(events[i], 'label')),
                                    style: labelS,
                                    maxLines: events.length > 4 ? 2 : 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (events[i]['value'] != null)
                                    Text(
                                      fmt(events[i]['value']),
                                      style: valueS,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.first,
    required this.last,
    required this.accent,
    required this.filled,
  });
  final bool first, last, filled;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final line = Paint()
      ..color = accent.withValues(alpha: 0.6)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(x, first ? 12 : 0),
      Offset(x, last ? 12 : size.height),
      line,
    );
    canvas.drawCircle(
      Offset(x, 12),
      9,
      Paint()..color = filled ? accent : inkBlack,
    );
    canvas.drawCircle(
      Offset(x, 12),
      9,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_RailPainter o) => false;
}
