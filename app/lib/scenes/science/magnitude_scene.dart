import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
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
    final l = context.l10n;
    final items = objs(scene, 'items');
    String line(Map<String, dynamic> m) =>
        '${m['label']} ${fmtNum(m['value'])}${m['unit'] == null ? '' : ' ${m['unit']}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.0,
      summary: l.sciMagnitudeSummary(items.map(line).join(', ')),
      painter: (t, loop) => _MagPainter(
        t,
        loop,
        accent,
        l.sciLogScaleNote,
        [for (final m in items) numOf(m['value']) ?? 1.0],
        [for (final m in items) '${m['label']}'],
        [
          for (final m in items)
            '${groupDigits(fmtNum(m['value']))}${m['unit'] == null ? '' : ' ${m['unit']}'}',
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
    this.note,
    this.values,
    this.labels,
    this.texts,
  );

  /// "log scale: each tick is ×10", in the UI language.
  final String note;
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
    final left = 26.0, right = size.width - 26, y = size.height * 0.46;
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
    // Each label block (name over value) goes above or below the ruler on the first free "level":
    // a level is free when no block there overlaps it sideways and no shorter stem crosses it.
    final maxW = size.width * 0.44;
    const maxLevels = [3, 2]; // up, down
    final placed = <List<Rect>>[
      [],
      [],
    ]; // per side: x-extent blocks (y is the level)
    final levelsOf = <List<int>>[[], []];
    for (var k = 0; k < order.length; k++) {
      final i = order[k];
      final w = math.min(
        maxW,
        math.max(
          textWidth(labels[i], 14, weight: FontWeight.w700),
          textWidth(texts[i], 13, weight: FontWeight.w700),
        ),
      );
      final cx = x(logs[i]);
      final dx = cx.clamp(w / 2 + 2, size.width - w / 2 - 2);
      final box = Rect.fromLTWH(dx - w / 2 - 4, 0, w + 8, 1);
      // a marker close to a tick number goes above the ruler, so its stem never crosses that number
      final nearTick = [
        for (var e = lo; e <= hi; e += every) (x(e.toDouble()) - cx).abs(),
      ].any((d) => d < 16);
      var side = nearTick || k.isEven ? 0 : 1, level = -1;
      for (final sd in [side, 1 - side]) {
        for (var l = 0; l < maxLevels[sd] && level < 0; l++) {
          final clash = [
            for (var q = 0; q < placed[sd].length; q++)
              if (levelsOf[sd][q] == l && placed[sd][q].overlaps(box) ||
                  levelsOf[sd][q] < l &&
                      cx >= placed[sd][q].left - 3 &&
                      cx <= placed[sd][q].right + 3)
                q,
          ];
          if (clash.isEmpty) {
            level = l;
            side = sd;
          }
        }
        if (level >= 0) break;
      }
      // nothing free: overlap is unavoidable, keep the shortest stem
      if (level < 0) {
        level = 0;
      }
      placed[side].add(box);
      levelsOf[side].add(level);
      final p = part(t, 0.15 * k, 0.55 + 0.15 * k);
      final up = side == 0;
      final at = Offset(cx, y);
      final tipDist = up ? 30.0 + level * 40 : 48.0 + level * 40;
      final tip = at + Offset(0, (up ? -1 : 1) * tipDist * p);
      canvas.drawLine(
        at,
        tip,
        Paint()
          ..color = accent
          ..strokeWidth = 3,
      );
      drawMark(canvas, at, 9, 'accent', Paint()..color = Colors.white);
      drawMark(canvas, at, 5, 'accent', Paint()..color = accent);
      paintText(
        canvas,
        labels[i],
        Offset(dx, tip.dy + (up ? -27 : 15)),
        size: 14,
        weight: FontWeight.w700,
        maxWidth: w + 1,
        maxLines: 1,
        color: Colors.white.withValues(alpha: p),
      );
      paintText(
        canvas,
        texts[i],
        Offset(dx, tip.dy + (up ? -10 : 33)),
        size: 13,
        maxWidth: w + 1,
        maxLines: 1,
        color: accent.withValues(alpha: p),
        weight: FontWeight.w700,
      );
    }
    paintText(
      canvas,
      note,
      Offset(size.width / 2, size.height - 9),
      size: 12,
      color: Colors.white.withValues(alpha: 0.6),
      maxWidth: size.width - 20,
    );
  }
}
