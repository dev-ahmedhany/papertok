import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../fit_text.dart';
import '../scene_common.dart';
import 'charts_common.dart';

Path _sector(Offset c, double r0, double r1, double a0, double a1) {
  final outer = Rect.fromCircle(center: c, radius: r1);
  final inner = Rect.fromCircle(center: c, radius: r0);
  return Path()
    ..arcTo(outer, a0, a1 - a0, true)
    ..arcTo(inner, a1, a0 - a1, false)
    ..close();
}

/// A ring cut into parts. Each part has its own fill level and hatching, and the legend prints every
/// label with its value, so the parts are told apart without colour.
class DonutScene extends SceneBase {
  const DonutScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final parts = objects(scene, 'parts');
    final unit = scene.str('unit');
    final values = [for (final p in parts) dbl(p['value']).abs()];
    return ChartFrame(
      dense: parts.length > 4,
      scene: scene,
      accent: accent,
      summary: parts
          .map((p) => '${field(p, 'label')} ${valueText(p['value'], unit)}')
          .join(', '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: parts.length > 4 ? 120 : 190,
                height: parts.length > 4 ? 120 : 190,
                child: CustomPaint(
                  painter: _DonutPainter(values: values, accent: accent, t: t),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) SizedBox(height: parts.length > 4 ? 6 : 8),
              LayoutBuilder(
                builder: (context, box) => Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 16,
                      child: CustomPaint(painter: _SwatchPainter(accent, i)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FitText(
                        field(parts[i], 'label'),
                        style: labelStyle(16, 1),
                        maxLines: parts.length > 4 ? 1 : 2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    valueCell(
                      valueText(parts[i]['value'], unit),
                      valueStyle(16),
                      box.maxWidth * 0.6,
                    ),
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

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.color, this.index);
  final Color color;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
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
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter o) => o.index != index || o.color != color;
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.values, required this.accent, required this.t});
  final List<double> values;
  final Color accent;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    final c = size.center(Offset.zero);
    final r1 = size.width / 2, r0 = r1 * 0.58;
    if (total <= 0) return;
    var a = -math.pi / 2;
    final sweepAll = 2 * math.pi * t;
    var used = 0.0;
    for (var i = 0; i < values.length; i++) {
      final full = values[i] / total * 2 * math.pi;
      final room = math.max(0.0, math.min(full, sweepAll - used));
      used += full;
      if (room < 0.005) {
        a += full;
        continue;
      }
      const gap = 0.035;
      final path = _sector(c, r0, r1, a + gap, a + math.max(room - gap, gap));
      canvas.drawPath(
        path,
        Paint()..color = accent.withValues(alpha: shadeFor(i)),
      );
      paintTexture(
        canvas,
        path,
        Rect.fromCircle(center: c, radius: r1),
        i,
        gap: 6,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      a += full;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter o) => true;
}

/// A dial from a minimum to a maximum. The value is printed in the middle, the ends are labelled.
class GaugeScene extends SceneBase {
  const GaugeScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final value = dbl(scene.data['value']);
    final lo = dbl(scene.data['min']),
        hi = scene.data['max'] == null ? 100.0 : dbl(scene.data['max']);
    final unit = scene.str('unit');
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n.chartGaugeSummary(
        valueText(scene.data['value'], unit),
        fmt(lo),
        fmt(hi),
      ),
      child: ChartAnim(
        builder: (context, t) => SizedBox(
          height: 280,
          width: double.infinity,
          child: CustomPaint(
            painter: _GaugePainter(
              fraction: hi == lo
                  ? 0
                  : ((value - lo) / (hi - lo)).clamp(0.0, 1.0) * t,
              valueText: valueText(scene.data['value'], unit),
              lo: abbr(scene.data['min'] ?? 0),
              hi: abbr(scene.data['max'] ?? 100),
              accent: accent,
              scaler: scaler,
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.fraction,
    required this.valueText,
    required this.lo,
    required this.hi,
    required this.accent,
    required this.scaler,
  });
  final double fraction;
  final String valueText, lo, hi;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    // rows under the arc, top to bottom: the end labels, then the value (up to two lines): the dial
    // takes what is left, so the rows never overlap each other or the caption
    final endStyle = labelStyle(14, 0.9);
    final endH = lineHeight(endStyle, scaler);
    final value = FitLabel(
      valueText,
      display(34),
      size.width - 28,
      scaler,
      maxLines: 2,
      align: TextAlign.center,
    );
    final below = 16 + endH + 6 + value.size.height + 4;
    final r = math.max(
      40.0,
      math.min(size.width / 2 - 14, size.height - 14 - below),
    );
    final c = Offset(size.width / 2, r + 14);
    final rect = Rect.fromCircle(center: c, radius: r);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, track);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * fraction,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );
    // tick marks every quarter: a shape cue next to the colour
    for (var i = 0; i <= 4; i++) {
      final a = math.pi + math.pi * i / 4;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (r - 18),
        c + Offset(math.cos(a), math.sin(a)) * (r - 28),
        Paint()
          ..color = Colors.white54
          ..strokeWidth = 2,
      );
    }
    final a = math.pi + math.pi * fraction;
    canvas.drawLine(
      c,
      c + Offset(math.cos(a), math.sin(a)) * (r - 34),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 8, Paint()..color = Colors.white);
    // the end labels sit on their own row under the arc; the value goes below that row, so the
    // three never share a baseline
    value.paint(
      canvas,
      Offset(c.dx - value.size.width / 2, c.dy + 16 + endH + 6),
    );
    // the end labels sit under the ends of the arc (not on the round caps), inside the chart
    drawText(
      canvas,
      lo,
      Offset(c.dx - r - 11, c.dy + 16),
      endStyle,
      anchor: Alignment.topLeft,
      maxWidth: 70,
      scaler: scaler,
    );
    drawText(
      canvas,
      hi,
      Offset(c.dx + r + 11, c.dy + 16),
      endStyle,
      anchor: Alignment.topRight,
      maxWidth: 70,
      scaler: scaler,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter o) => true;
}

/// One percentage as a ring, the number in the middle.
class PercentRingScene extends SceneBase {
  const PercentRingScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = dbl(scene.data['percent']).clamp(0.0, 100.0);
    final label = scene.str('label');
    final caption = scene.str('caption').toLowerCase();
    // the label is not printed twice when the caption already says it
    final showLabel =
        label.isNotEmpty && !caption.contains(label.trim().toLowerCase());
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n
          .chartPercentSummary(fmt(scene.data['percent']), label)
          .trim(),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                width: 200,
                height: 200,
                child: CustomPaint(
                  painter: _RingPainter(
                    fraction: p / 100 * t,
                    text: '${fmt(scene.data['percent'])}%',
                    accent: accent,
                    scaler: scaler,
                  ),
                ),
              ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 12),
              FitText(label, style: labelStyle(18, 1), maxLines: 3),
            ],
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.text,
    required this.accent,
    required this.scaler,
  });
  final double fraction;
  final String text;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 14;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );
    drawText(
      canvas,
      text,
      c,
      display(46),
      anchor: Alignment.center,
      maxWidth: (r - 11) * 1.55,
      fit: true,
      scaler: scaler,
      align: TextAlign.center,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => true;
}

/// 100 squares, N of them filled (filled = solid, the rest = outline: a shape difference, not a hue one).
class WaffleScene extends SceneBase {
  const WaffleScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final filled = dbl(scene.data['filled']).clamp(0.0, 100.0);
    final label = scene.str('label');
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n
          .chartWaffleSummary(fmt(scene.data['filled']), label)
          .trim(),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: _WafflePainter(count: filled * t, accent: accent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // "37 / 100" is a number as written: it reads left to right in every language
            Row(
              textDirection: TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FitText(
                    fmt(scene.data['filled']),
                    style: display(44, color: readable(accent)),
                    maxLines: 1,
                    glue: false,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    ' / 100',
                    textDirection: TextDirection.ltr,
                    style: labelStyle(18, 0.9),
                  ),
                ),
              ],
            ),
            if (label.isNotEmpty)
              FitText(label, style: labelStyle(17, 1), maxLines: 3),
          ],
        ),
      ),
    );
  }
}

class _WafflePainter extends CustomPainter {
  _WafflePainter({required this.count, required this.accent});
  final double count;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    for (var i = 0; i < 100; i++) {
      final row = i ~/ 10, col = i % 10;
      // fill from the bottom-left, row by row
      final idx = (9 - row) * 10 + col;
      final rect = Rect.fromLTWH(
        col * cell + 2,
        row * cell + 2,
        cell - 4,
        cell - 4,
      );
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
      if (idx < count.floor()) {
        canvas.drawRRect(rr, Paint()..color = accent);
      } else if (idx < count) {
        canvas.drawRRect(rr, Paint()..color = accent.withValues(alpha: 0.5));
      } else {
        canvas.drawRRect(
          rr,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WafflePainter o) =>
      o.count != count || o.accent != accent;
}

/// One huge number that counts up to its value.
class BigCounterScene extends SceneBase {
  const BigCounterScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final raw = scene.data['value'];
    final value = dbl(raw);
    final unit = scene.str('unit');
    final label = scene.str('label');
    return ChartFrame(
      scene: scene,
      accent: accent,
      title: '',
      summary: '${valueText(raw, unit)} $label',
      child: ChartAnim(
        builder: (context, t) {
          final shown = t >= 1
              ? fmt(raw)
              : (raw is int || value == value.roundToDouble()
                    ? fmt((value * t).round())
                    : fmt(double.parse((value * t).toStringAsFixed(1))));
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FitText(
                shown,
                style: display(84, color: readable(accent)),
                maxLines: 1,
                glue: false,
              ),
              if (unit.isNotEmpty)
                FitText(unit, style: display(26, weight: FontWeight.w600)),
              const SizedBox(height: 10),
              FitText(label, style: labelStyle(21, 1), maxLines: 4),
            ],
          );
        },
      ),
    );
  }
}

/// A change from one value to another: ▲ / ▼ / ► and a signed amount (+3 / −3), never colour alone.
class DeltaScene extends SceneBase {
  const DeltaScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final from = scene.data['from'], to = scene.data['to'];
    final unit = scene.str('unit');
    final dir = scene.str('direction');

    final sign = dir == 'up' ? '+' : (dir == 'down' ? '−' : '±');
    final change = scene.data['change'];
    final label = scene.str('label');
    final l = context.l10n;
    final said = change == null
        ? l.chartDeltaSummary(dir, valueText(from, unit), valueText(to, unit))
        : l.chartDeltaSummaryBy(
            dir,
            valueText(from, unit),
            valueText(to, unit),
            valueText(change, unit),
          );
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: label.isEmpty ? said : l.chartLabelled(label, said),
      child: ChartAnim(
        builder: (context, t) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  arrowIcon(dir, 52, accent),
                  const SizedBox(width: 14),
                  // the number is never cut (it shrinks to fit); the unit sits on its own line
                  if (change != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FitText(
                            keepLtr(
                              '$sign${fmtRaw(change)}${unit == '%' ? '%' : ''}',
                            ),
                            style: display(48),
                            maxLines: 1,
                            glue: false,
                          ),
                          if (unit.isNotEmpty && unit != '%')
                            FitText(unit, style: display(28), maxLines: 3),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              // "12 → 15": numbers as written, read left to right in every language
              Wrap(
                textDirection: TextDirection.ltr,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  FitText(
                    valueText(from, unit),
                    maxLines: 2,
                    style: labelStyle(
                      24,
                      0.9,
                    ).copyWith(decoration: TextDecoration.lineThrough),
                  ),
                  Text('→', style: display(24, color: readable(accent))),
                  FitText(valueText(to, unit), style: display(30), maxLines: 2),
                ],
              ),
              const SizedBox(height: 8),
              FitText(label, style: labelStyle(19, 1), maxLines: 3),
            ],
          ),
        ),
      ),
    );
  }
}
