import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A curve of the named shape with a hatched fill (so the area is not only a colour), the mean
/// marked by a labelled dashed line and the spread by a labelled bracket.
class DistributionScene extends SceneBase {
  const DistributionScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final shape = scene.str('shape');
    final mean = scene.data['mean'] == null ? null : fmtNum(scene.data['mean']);
    final spread = scene.data['spread'] == null
        ? null
        : fmtNum(scene.data['spread']);
    final unit = scene.str('unit');
    final l = context.l10n;
    String withUnit(String v) => unit.isEmpty ? v : '$v $unit';
    // the painted labels, e.g. "mean 12 kg" (also part of what a screen reader hears)
    final meanText = mean == null ? null : l.sciMean(withUnit(mean));
    final spreadText = spread == null ? null : l.sciSpread(withUnit(spread));
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.35,
      summary: [
        distributionName(l, shape, scene.str('x_label')),
        ?meanText,
        ?spreadText,
      ].join(', '),
      painter: (t, loop) => _DistPainter(
        t,
        loop,
        accent,
        shape,
        scene.str('x_label'),
        meanText,
        spreadText,
      ),
    );
  }
}

/// "Normal distribution of <label>" for a screen reader (unknown shapes: "Distribution of …").
String distributionName(AppLocalizations l, String shape, String label) =>
    switch (shape) {
      'normal' => l.sciDistNormal(label),
      'skewed_right' => l.sciDistSkewedRight(label),
      'skewed_left' => l.sciDistSkewedLeft(label),
      'bimodal' => l.sciDistBimodal(label),
      'uniform' => l.sciDistUniform(label),
      'heavy_tail' => l.sciDistHeavyTail(label),
      _ => l.sciDistOther(label),
    };

class _DistPainter extends SciencePainter {
  _DistPainter(
    super.t,
    super.loop,
    super.accent,
    this.shape,
    this.xLabel,
    this.meanText,
    this.spreadText,
  );
  final String shape, xLabel;

  /// Localized labels ("mean 12 kg", "spread 3 kg"); null when the scene has no such value.
  final String? meanText, spreadText;

  double _g(double x, double m, double s) =>
      math.exp(-0.5 * math.pow((x - m) / s, 2));

  double y(double x) => switch (shape) {
    'skewed_right' => _g(math.log(x * 6 + 0.35), 0.3, 0.75) * 1.0,
    'skewed_left' => _g(math.log((1 - x) * 6 + 0.35), 0.3, 0.75),
    'bimodal' => 0.9 * _g(x, 0.28, 0.09) + 0.75 * _g(x, 0.72, 0.1),
    'uniform' =>
      0.7 / (1 + math.exp(-60 * (x - 0.15))) / (1 + math.exp(60 * (x - 0.85))),
    'heavy_tail' => 1 / (1 + math.pow((x - 0.5) / 0.1, 2)),
    _ => _g(x, 0.5, 0.14),
  };

  /// x (0..1) of the mean marker for this shape
  double get meanX => switch (shape) {
    'skewed_right' => 0.36,
    'skewed_left' => 0.64,
    'bimodal' => 0.5,
    _ => 0.5,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final left = 16.0,
        right = size.width - 16,
        base = size.height * 0.76,
        top = size.height * 0.14;
    final w = right - left;
    final maxY = [for (var i = 0; i <= 120; i++) y(i / 120)].reduce(math.max);
    Offset pt(double x) =>
        Offset(left + w * x, base - (base - top) * y(x) / maxY);
    final shown = t;
    final path = Path()..moveTo(left, base);
    final curve = Path();
    for (var i = 0; i <= 120; i++) {
      final x = i / 120;
      if (x > shown) break;
      final p = pt(x);
      path.lineTo(p.dx, p.dy);
      i == 0 ? curve.moveTo(p.dx, p.dy) : curve.lineTo(p.dx, p.dy);
    }
    path.lineTo(left + w * math.min(shown, 1.0), base);
    path.close();
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = accent.withValues(alpha: 0.2),
    );
    final hatch = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width; x += 12) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        hatch,
      );
    }
    canvas.restore();
    canvas.drawPath(
      curve,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(
      Offset(left, base),
      Offset(right, base),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = 2,
    );
    paintText(
      canvas,
      xLabel,
      Offset(size.width / 2, base + 26),
      size: 14,
      maxWidth: size.width - 20,
      color: Colors.white.withValues(alpha: 0.8),
    );
    final meanText = this.meanText, spreadText = this.spreadText;
    if (meanText != null && t >= 0.95) {
      final mx = left + w * meanX;
      dashedLine(
        canvas,
        Offset(mx, base),
        Offset(mx, top - 6),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.5,
      );
      paintText(
        canvas,
        meanText,
        Offset(mx, top - 18),
        size: 15,
        weight: FontWeight.w700,
        maxWidth: size.width * 0.6,
      );
    }
    if (spreadText != null && t >= 0.95) {
      final a = Offset(left + w * (meanX - 0.14), base + 8),
          b = Offset(left + w * (meanX + 0.14), base + 8);
      final p = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.5;
      canvas.drawLine(a, b, p);
      canvas.drawLine(a + const Offset(0, -5), a + const Offset(0, 5), p);
      canvas.drawLine(b + const Offset(0, -5), b + const Offset(0, 5), p);
      paintText(
        canvas,
        spreadText,
        Offset(meanX * w + left, base + 50),
        size: 13,
        maxWidth: size.width * 0.6,
        color: Colors.white.withValues(alpha: 0.85),
      );
    }
  }
}
