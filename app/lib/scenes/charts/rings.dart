import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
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
                width: 190,
                height: 190,
                child: CustomPaint(
                  painter: _DonutPainter(values: values, accent: accent, t: t),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 16,
                    child: CustomPaint(painter: _SwatchPainter(accent, i)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      field(parts[i], 'label'),
                      style: labelStyle(16, 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      valueText(parts[i]['value'], unit),
                      style: valueStyle(16),
                      maxLines: 2,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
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
    if (index.isOdd) {
      hatch(canvas, path, rect, Colors.black.withValues(alpha: 0.45), gap: 5);
    }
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
      if (i.isOdd) {
        hatch(
          canvas,
          path,
          Rect.fromCircle(center: c, radius: r1),
          Colors.black.withValues(alpha: 0.45),
        );
      }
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
      summary:
          '${valueText(scene.data['value'], unit)} on a scale from ${fmt(lo)} to ${fmt(hi)}',
      child: ChartAnim(
        builder: (context, t) => SizedBox(
          height: 190,
          width: double.infinity,
          child: CustomPaint(
            painter: _GaugePainter(
              fraction: hi == lo
                  ? 0
                  : ((value - lo) / (hi - lo)).clamp(0.0, 1.0) * t,
              valueText: valueText(scene.data['value'], unit),
              lo: fmt(scene.data['min'] ?? 0),
              hi: fmt(scene.data['max'] ?? 100),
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
    final r = math.min(size.width / 2 - 14, size.height - 40);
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
    drawText(
      canvas,
      valueText,
      c + const Offset(0, 22),
      display(34),
      anchor: Alignment.topCenter,
      maxWidth: size.width - 20,
      scaler: scaler,
    );
    drawText(
      canvas,
      lo,
      Offset(c.dx - r, c.dy + 8),
      labelStyle(13),
      anchor: Alignment.topCenter,
      maxWidth: 60,
      scaler: scaler,
    );
    drawText(
      canvas,
      hi,
      Offset(c.dx + r, c.dy + 8),
      labelStyle(13),
      anchor: Alignment.topCenter,
      maxWidth: 60,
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
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: '${fmt(scene.data['percent'])} percent $label',
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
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
            const SizedBox(height: 12),
            Text(label, style: labelStyle(18, 1), textAlign: TextAlign.center),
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
      maxWidth: r * 1.5,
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
      summary: '${fmt(scene.data['filled'])} out of 100 $label',
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: CustomPaint(
                    painter: _WafflePainter(count: filled * t, accent: accent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          fmt(scene.data['filled']),
                          style: display(44, color: accent),
                        ),
                        Text(' / 100', style: labelStyle(18, 0.7)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: labelStyle(17, 1))),
              ],
            ),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(shown, style: display(84, color: accent)),
              ),
              if (unit.isNotEmpty)
                Text(unit, style: display(26, weight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text(label, style: labelStyle(21, 1)),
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
    final glyph = dir == 'up' ? '▲' : (dir == 'down' ? '▼' : '►');
    final sign = dir == 'up' ? '+' : (dir == 'down' ? '−' : '±');
    final word = dir == 'up' ? 'up' : (dir == 'down' ? 'down' : 'no change');
    final change = scene.data['change'];
    final label = scene.str('label');
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary:
          '$word from ${valueText(from, unit)} to ${valueText(to, unit)}'
          '${change == null ? '' : ', by ${valueText(change, unit)}'} $label',
      child: ChartAnim(
        builder: (context, t) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(glyph, style: display(64, color: accent)),
                  const SizedBox(width: 14),
                  if (change != null)
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$sign${valueText(change, unit)}',
                          style: display(56),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    valueText(from, unit),
                    style: labelStyle(
                      24,
                      0.7,
                    ).copyWith(decoration: TextDecoration.lineThrough),
                  ),
                  Text('→', style: display(24, color: accent)),
                  Text(valueText(to, unit), style: display(30)),
                ],
              ),
              const SizedBox(height: 8),
              Text(label, style: labelStyle(19, 1)),
            ],
          ),
        ),
      ),
    );
  }
}
