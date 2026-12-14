import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../fit_text.dart';
import '../scene_common.dart';
import 'charts_common.dart';

/// Horizontal bars, one per value. The highlighted bar is solid and starred; the others are outlined
/// and hatched, and every bar prints its value, so nothing depends on colour.
class BarScene extends SceneBase {
  const BarScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final bars = objects(scene, 'bars');
    final unit = scene.str('unit');
    final top = bars.fold<double>(
      0,
      (m, b) => math.max(m, dbl(b['value']).abs()),
    );
    return ChartFrame(
      dense: bars.length > 4,
      scene: scene,
      accent: accent,
      summary: bars
          .map((b) => '${field(b, 'label')} ${valueText(b['value'], unit)}')
          .join(', '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < bars.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, box) => Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: FitText(
                        '${bars[i]['highlight'] == true ? '★ ' : ''}${field(bars[i], 'label')}',
                        style:
                            labelStyle(
                              16,
                              bars[i]['highlight'] == true ? 1 : 0.8,
                            ).copyWith(
                              fontWeight: bars[i]['highlight'] == true
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                        maxLines: bars.length > 4 ? 1 : 2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // the value never wraps ("percent / pts") and is never cut: it keeps one line
                    valueCell(
                      valueText(bars[i]['value'], unit),
                      valueStyle(18),
                      box.maxWidth * 0.65,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              hbar(
                top == 0
                    ? 0
                    : dbl(bars[i]['value']).abs() /
                          top *
                          stagger(t, i, bars.length),
                accent,
                solid: bars[i]['highlight'] == true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Stacked rows: each part has its own fill level and hatching, a legend names them, and the numbers
/// are printed under each bar.
class StackedBarScene extends SceneBase {
  const StackedBarScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final series = strings(scene, 'series');
    final rows = objects(scene, 'rows');
    final unit = scene.str('unit');
    final scaler = MediaQuery.textScalerOf(context);
    final top = rows.fold<double>(
      0,
      (m, r) =>
          math.max(m, numbers(r['values']).fold(0.0, (a, b) => a + b.abs())),
    );
    String parts(Map<String, dynamic> r) {
      final v = numbers(r['values']);
      return [
        for (var i = 0; i < v.length && i < series.length; i++)
          '${series[i]} ${valueText(v[i], unit)}',
      ].join(' · ');
    }

    return ChartFrame(
      dense: rows.length > 3,
      scene: scene,
      accent: accent,
      summary: rows.map((r) => '${field(r, 'label')}: ${parts(r)}').join('; '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              // A legend entry never gets wider than the chart: a long series name wraps instead of overflowing.
              builder: (context, box) => Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < series.length; i++)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 22,
                            height: 14,
                            child: CustomPaint(
                              painter: _SegmentPainter(
                                color: accent,
                                index: i,
                                from: 0,
                                to: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: FitText(
                              series[i],
                              style: labelStyle(13),
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const SizedBox(height: 8),
              FitText(
                field(rows[r], 'label'),
                style: labelStyle(15, 1),
                maxLines: 1,
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 26,
                width: double.infinity,
                child: CustomPaint(
                  painter: _StackPainter(
                    values: numbers(rows[r]['values']),
                    top: top,
                    accent: accent,
                    t: stagger(t, r, rows.length),
                    scaler: scaler,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _PartsText(
                full: parts(rows[r]),
                compact:
                    '${numbers(rows[r]['values']).map(fmt).join(' · ')}'
                    '${unit.isEmpty ? '' : (unit == '%' ? '%' : ' $unit')}',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SegmentPainter extends CustomPainter {
  _SegmentPainter({
    required this.color,
    required this.index,
    required this.from,
    required this.to,
  });
  final Color color;
  final int index;
  final double from, to;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      size.width * from,
      0,
      size.width * to,
      size.height,
    );
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect.deflate(0.5), const Radius.circular(3)),
      );
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: shadeFor(index)),
    );
    paintTexture(canvas, path, rect, index);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_SegmentPainter o) => true;
}

class _StackPainter extends CustomPainter {
  _StackPainter({
    required this.values,
    required this.top,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final List<double> values;
  final double top, t;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (top <= 0) return;
    var x = 0.0;
    for (var i = 0; i < values.length; i++) {
      final w = values[i].abs() / top * size.width * t;
      final p = _SegmentPainter(
        color: accent,
        index: i,
        from: x / size.width,
        to: (x + w) / size.width,
      );
      p.paint(canvas, size);
      x += w;
    }
  }

  @override
  bool shouldRepaint(_StackPainter o) => true;
}

/// Vertical bars for how values spread over bins. Counts are printed above the bars; the tallest bin is solid.
class HistogramScene extends SceneBase {
  const HistogramScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final bins = objects(scene, 'bins');
    final unit = scene.str('unit');
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: bins
          .map((b) => '${field(b, 'label')} ${valueText(b['count'], unit)}')
          .join(', '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 220,
              child: CustomPaint(
                painter: _HistogramPainter(
                  bins: bins,
                  accent: accent,
                  t: t,
                  scaler: scaler,
                ),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(height: 10),
              FitText(
                context.l10n.chartCountsIn(unit),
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

class _HistogramPainter extends CustomPainter {
  _HistogramPainter({
    required this.bins,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final List<Map<String, dynamic>> bins;
  final Color accent;
  final double t;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty) return;
    final counts = [for (final b in bins) dbl(b['count']).abs()];
    final top = counts.reduce(math.max);
    if (top <= 0) return;
    final catStyle = labelStyle(12, 0.85), numStyle = valueStyle(12);
    final labelH = lineHeight(catStyle, scaler) + 8;
    final valueH = lineHeight(numStyle, scaler) + 4;
    final plotH = size.height - labelH - valueH;
    final slot = size.width / bins.length;
    final peak = counts.indexOf(top);
    // labels that do not fit under/over their bar are thinned out, never run together
    // up to five bins keep every label (shrunk to the 12px floor, then ellipsized)
    final n = bins.length;
    final widest = bins
        .map((b) => textWidth(field(b, 'label'), catStyle, scaler))
        .reduce(math.max);
    // first, last and middle label always; the others only where they keep clear of their neighbours
    // (up to five bins keep every label, shrunk to the 12px floor, then ellipsized)
    final shownLabels = <int>[];
    final order = [
      0,
      if (n > 1) n - 1,
      if (n > 2) n ~/ 2,
      for (var i = 1; i < n - 1; i++)
        if (i != n ~/ 2) i,
    ];
    for (final i in order) {
      final clear =
          bins.length <= 5 ||
          shownLabels.every((j) => (i - j).abs() * slot >= widest + 6);
      final mustShow = i == 0 || i == n - 1 || i == n ~/ 2;
      if (clear || mustShow) shownLabels.add(i);
    }
    shownLabels.sort();
    double gapOf(int i) {
      var g = n.toDouble();
      for (final j in shownLabels) {
        if (j != i) g = math.min(g, (i - j).abs().toDouble());
      }
      return g;
    }

    final numsFit =
        bins
            .map((b) => textWidth(fmt(b['count']), numStyle, scaler))
            .reduce(math.max) <=
        slot - 2;
    for (var i = 0; i < bins.length; i++) {
      final h = plotH * counts[i] / top * stagger(t, i, bins.length);
      final rect = Rect.fromLTWH(
        i * slot + slot * 0.1,
        valueH + plotH - h,
        slot * 0.8,
        h,
      );
      final rr = RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      if (i == peak) {
        canvas.drawRRect(rr, Paint()..color = accent);
      } else {
        canvas.drawRRect(rr, Paint()..color = accent.withValues(alpha: 0.2));
        hatch(
          canvas,
          Path()..addRRect(rr),
          rect,
          accent.withValues(alpha: 0.5),
        );
        canvas.drawRRect(
          rr.deflate(1),
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
      // too crowded for every count: only the tallest bin keeps its number (the rest is in the
      // screen-reader label)
      if (numsFit || i == peak) {
        // keep the number inside the chart: the last bin's number is pulled in from the edge
        final nw = textWidth(fmt(bins[i]['count']), numStyle, scaler);
        final nx = rect.center.dx
            .clamp(
              math.min(nw / 2 + 2, size.width / 2),
              math.max(size.width - nw / 2 - 2, size.width / 2),
            )
            .toDouble();
        drawText(
          canvas,
          fmt(bins[i]['count']),
          Offset(nx, rect.top - 3),
          numStyle,
          anchor: Alignment.bottomCenter,
          maxWidth: numsFit ? slot : size.width,
          scaler: scaler,
        );
      }
      if (shownLabels.contains(i)) {
        drawText(
          canvas,
          field(bins[i], 'label'),
          Offset(rect.center.dx, size.height - labelH + 5),
          catStyle,
          anchor: Alignment.topCenter,
          maxWidth: math.min(
            slot * gapOf(i) - 8,
            2 * math.min(rect.center.dx, size.width - rect.center.dx),
          ),
          scaler: scaler,
        );
      }
    }
    canvas.drawLine(
      Offset(0, valueH + plotH),
      Offset(size.width, valueH + plotH),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_HistogramPainter o) => true;
}

/// A value with its low and high bounds: a dot between two caps, printed as "12 (8 to 16)".
class ErrorBarsScene extends SceneBase {
  const ErrorBarsScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final items = objects(scene, 'items');
    final unit = scene.str('unit');
    final scaler = MediaQuery.textScalerOf(context);
    final lows = [for (final i in items) dbl(i['low'])];
    final highs = [for (final i in items) dbl(i['high'])];
    final lo = lows.isEmpty ? 0.0 : math.min(0.0, lows.reduce(math.min));
    final hi = highs.isEmpty ? 1.0 : highs.reduce(math.max);
    final l = context.l10n;
    // "12% (8 to 16%)"; a longer unit is said once at the end: "1,000 (900 to 1,100) percent pts"
    String range(Map<String, dynamic> i) => unit.isEmpty || unit == '%'
        ? l.chartRange(
            valueText(i['value'], unit),
            fmt(i['low']),
            valueText(i['high'], unit),
          )
        : l.chartRangeUnit(
            fmt(i['value']),
            fmt(i['low']),
            fmt(i['high']),
            unit,
          );
    return ChartFrame(
      dense: items.length > 3,
      scene: scene,
      accent: accent,
      summary: items.map((i) => '${field(i, 'label')} ${range(i)}').join('; '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var n = 0; n < items.length; n++) ...[
              if (n > 0) const SizedBox(height: 16),
              FitText(
                field(items[n], 'label'),
                style: labelStyle(16, 1),
                maxLines: items.length > 3 ? 1 : 2,
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 26,
                child: CustomPaint(
                  painter: _ErrorPainter(
                    value: dbl(items[n]['value']),
                    low: dbl(items[n]['low']),
                    high: dbl(items[n]['high']),
                    lo: lo,
                    hi: hi,
                    accent: accent,
                    t: stagger(t, n, items.length),
                    scaler: scaler,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FitText(range(items[n]), style: valueStyle(15), maxLines: 2),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorPainter extends CustomPainter {
  _ErrorPainter({
    required this.value,
    required this.low,
    required this.high,
    required this.lo,
    required this.hi,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final double value, low, high, lo, hi, t;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    double x(double v) => 8 + (size.width - 16) * ((v - lo) / span);
    final y = size.height / 2;
    canvas.drawLine(
      Offset(8, y),
      Offset(size.width - 8, y),
      Paint()
        ..color = Colors.white12
        ..strokeWidth = 2,
    );
    final a = x(value) + (x(low) - x(value)) * t,
        b = x(value) + (x(high) - x(value)) * t;
    final p = Paint()
      ..color = accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(a, y), Offset(b, y), p);
    canvas.drawLine(Offset(a, y - 9), Offset(a, y + 9), p);
    canvas.drawLine(Offset(b, y - 9), Offset(b, y + 9), p);
    canvas.drawCircle(Offset(x(value), y), 8 * t, Paint()..color = accent);
    canvas.drawCircle(
      Offset(x(value), y),
      8 * t,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ErrorPainter o) => true;
}

/// Items from best to worst. The place is printed in a badge (1, 2, 3), the first is filled.
class RankingScene extends SceneBase {
  const RankingScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final items = objects(scene, 'items');
    final vals = [
      for (final i in items)
        if (i['value'] is num) dbl(i['value']).abs(),
    ];
    final top = vals.isEmpty ? 0.0 : vals.reduce(math.max);
    return ChartFrame(
      dense: items.length > 4,
      scene: scene,
      accent: accent,
      summary: [
        for (var i = 0; i < items.length; i++)
          '${i + 1}. ${field(items[i], 'label')}${items[i]['value'] is num ? ' ${fmt(items[i]['value'])}' : ''}',
      ].join(', '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) SizedBox(height: items.length > 4 ? 8 : 12),
              Opacity(
                opacity: stagger(t, i, items.length),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == 0 ? accent : Colors.transparent,
                        border: Border.all(color: accent, width: 2),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: display(
                          17,
                          color: i == 0 ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FitText(
                            field(items[i], 'label'),
                            style: labelStyle(17, 1),
                            maxLines: items.length > 4 ? 1 : 2,
                          ),
                          if (items[i]['value'] is num && top > 0) ...[
                            const SizedBox(height: 5),
                            hbar(
                              dbl(items[i]['value']).abs() /
                                  top *
                                  stagger(t, i, items.length),
                              accent,
                              solid: i == 0,
                              height: 8,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (items[i]['value'] is num) ...[
                      const SizedBox(width: 10),
                      valueCell(fmt(items[i]['value']), valueStyle(17), 110),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Two values side by side with an arrow (▲ up, ▼ down) between them.
class BeforeAfterScene extends SceneBase {
  const BeforeAfterScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final before = dbl(scene.data['before']), after = dbl(scene.data['after']);
    final unit = scene.str('unit');
    final scaler = MediaQuery.textScalerOf(context);
    final arrow = arrowFor(before, after);
    final word = directionWord(context.l10n, arrow);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary:
          '${scene.str('before_label')} ${valueText(scene.data['before'], unit)}, '
          '${scene.str('after_label')} ${valueText(scene.data['after'], unit)}, $word',
      child: ChartAnim(
        builder: (context, t) => SizedBox(
          height: 250,
          width: double.infinity,
          child: CustomPaint(
            painter: _BeforeAfterPainter(
              before: before,
              after: after,
              beforeText: valueText(scene.data['before'], unit),
              afterText: valueText(scene.data['after'], unit),
              beforeLabel: scene.str('before_label'),
              afterLabel: scene.str('after_label'),
              arrow: arrow,
              accent: accent,
              t: t,
              scaler: scaler,
            ),
          ),
        ),
      ),
    );
  }
}

class _BeforeAfterPainter extends CustomPainter {
  _BeforeAfterPainter({
    required this.before,
    required this.after,
    required this.beforeText,
    required this.afterText,
    required this.beforeLabel,
    required this.afterLabel,
    required this.arrow,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final double before, after, t;
  final String beforeText, afterText, beforeLabel, afterLabel, arrow;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final top = math.max(before.abs(), after.abs());
    final labelH = lineHeight(labelStyle(14), scaler) * 2 + 14;
    final valueH = lineHeight(valueStyle(18), scaler) * 2 + 8;
    final plotH = size.height - labelH - valueH;
    final w = size.width * 0.3;
    final xs = [size.width * 0.04, size.width * 0.66];
    final vals = [before.abs(), after.abs()];
    for (var i = 0; i < 2; i++) {
      final h = top == 0 ? 0.0 : plotH * vals[i] / top * t;
      final rect = Rect.fromLTWH(xs[i], valueH + plotH - h, w, h);
      final rr = RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      if (i == 1) {
        canvas.drawRRect(rr, Paint()..color = accent);
      } else {
        canvas.drawRRect(rr, Paint()..color = accent.withValues(alpha: 0.18));
        hatch(
          canvas,
          Path()..addRRect(rr),
          rect,
          accent.withValues(alpha: 0.5),
        );
        canvas.drawRRect(
          rr.deflate(1),
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      drawText(
        canvas,
        i == 0 ? beforeText : afterText,
        Offset(rect.center.dx, rect.top - 4),
        valueStyle(18),
        anchor: Alignment.bottomCenter,
        // stays inside the chart: at most up to the nearer edge on either side of the bar
        maxWidth: 2 * math.min(rect.center.dx, size.width - rect.center.dx),
        scaler: scaler,
        align: TextAlign.center,
        fit: true,
        maxLines: 2,
        minPx: 14,
      );
      drawText(
        canvas,
        i == 0 ? beforeLabel : afterLabel,
        Offset(rect.center.dx, size.height - labelH + 8),
        labelStyle(14, 0.9),
        anchor: Alignment.topCenter,
        maxWidth: w + 20,
        scaler: scaler,
        align: TextAlign.center,
        // a long single word is cut with an ellipsis rather than broken in two
        maxLines: (i == 0 ? beforeLabel : afterLabel).contains(' ') ? 2 : 1,
      );
    }
    paintArrow(
      canvas,
      Offset(size.width / 2, valueH + plotH / 2),
      44,
      arrow,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(_BeforeAfterPainter o) => true;
}

/// The numbers under a stacked bar: "Series 30 · Series 20", or when that would need more than two
/// lines just the numbers in legend order (the legend names the series).
class _PartsText extends StatelessWidget {
  const _PartsText({required this.full, required this.compact});
  final String full, compact;

  @override
  Widget build(BuildContext context) {
    final style = labelStyle(13, 0.85);
    return LayoutBuilder(
      builder: (context, box) {
        final tp = TextPainter(
          text: TextSpan(text: full, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
        )..layout(maxWidth: box.maxWidth);
        return FitText(
          tp.didExceedMaxLines ? compact : full,
          style: style,
          maxLines: 2,
        );
      },
    );
  }
}
