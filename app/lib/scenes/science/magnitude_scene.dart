import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// 2-5 values that differ by orders of magnitude on a log ruler. Every marker writes its label and
/// value; decade ticks are labelled 10^n, so the scale is explicit.
class MagnitudeScene extends SceneBase {
  const MagnitudeScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final items = objs(scene, 'items');
    String line(Map<String, dynamic> m) =>
        '${m['label']} ${fmtNum(m['value'])}${m['unit'] == null ? '' : ' ${m['unit']}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.3,
      summary: 'On a log scale: ${items.map(line).join(', ')}',
      painter: (t, loop) => _MagPainter(
        t,
        loop,
        accent,
        [for (final m in items) numOf(m['value']) ?? 1.0],
        [for (final m in items) '${m['label']}'],
        [
          for (final m in items)
            '${fmtNum(m['value'])}${m['unit'] == null ? '' : ' ${m['unit']}'}',
        ],
      ),
    );
  }
}

class _MagPainter extends SciencePainter {
  _MagPainter(
    super.t,
    super.loop,
    super.accent,
    this.values,
    this.labels,
    this.texts,
  );
  final List<double> values;
  final List<String> labels, texts;

  static const sup = {
    '-': '⁻',
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
  };
  String pow10(int e) => '10${'$e'.split('').map((c) => sup[c] ?? c).join()}';

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final logs = [
      for (final v in values) math.log(v <= 0 ? 1e-9 : v) / math.ln10,
    ];
    final lo = logs.reduce(math.min).floor(), hi = logs.reduce(math.max).ceil();
    final span = math.max(hi - lo, 1);
    final left = 26.0, right = size.width - 26, y = size.height * 0.5;
    double x(double l) => left + (right - left) * (l - lo) / span;
    final ruler = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(left, y),
      Offset(left + (right - left) * t, y),
      ruler,
    );
    final every = span > 8 ? 2 : 1;
    for (var e = lo; e <= hi; e += every) {
      canvas.drawLine(
        Offset(x(e.toDouble()), y - 7),
        Offset(x(e.toDouble()), y + 7),
        ruler,
      );
      paintText(
        canvas,
        pow10(e),
        Offset(x(e.toDouble()), y + 22),
        size: 12,
        maxWidth: 60,
        color: Colors.white.withValues(alpha: 0.75 * t),
      );
    }
    final order = List.generate(values.length, (i) => i)
      ..sort((a, b) => logs[a].compareTo(logs[b]));
    for (var k = 0; k < order.length; k++) {
      final i = order[k];
      final p = part(t, 0.15 * k, 0.55 + 0.15 * k);
      final up = k.isEven;
      final at = Offset(x(logs[i]), y);
      final tip = at + Offset(0, (up ? -1 : 1) * (46 + 20 * (k ~/ 2 % 2)) * p);
      canvas.drawLine(
        at,
        tip,
        Paint()
          ..color = accent
          ..strokeWidth = 3,
      );
      drawMark(canvas, at, 9, 'accent', Paint()..color = Colors.white);
      drawMark(canvas, at, 5, 'accent', Paint()..color = accent);
      final dx = tip.dx.clamp(size.width * 0.16, size.width * 0.84);
      paintText(
        canvas,
        labels[i],
        Offset(dx, tip.dy + (up ? -24 : 16)),
        size: 14,
        weight: FontWeight.w700,
        maxWidth: size.width * 0.3,
        color: Colors.white.withValues(alpha: p),
      );
      paintText(
        canvas,
        texts[i],
        Offset(dx, tip.dy + (up ? -8 : 34)),
        size: 13,
        maxWidth: size.width * 0.3,
        color: accent.withValues(alpha: p),
        weight: FontWeight.w700,
      );
    }
    paintText(
      canvas,
      'log scale: each tick is ×10',
      Offset(size.width / 2, size.height - 10),
      size: 12,
      color: Colors.white.withValues(alpha: 0.6),
      maxWidth: size.width - 20,
    );
  }
}
