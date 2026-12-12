import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// A short DNA sequence on a twisting double helix. Every base is a letter AND a shape
/// (A circle, C square, G triangle, T diamond), so no colour is needed to read it.
class DnaScene extends SceneBase {
  const DnaScene({super.key, required super.scene, required super.accent});

  static const pair = {'A': 'T', 'T': 'A', 'C': 'G', 'G': 'C'};

  @override
  Widget build(BuildContext context) {
    final seq = scene
        .str('sequence')
        .toUpperCase()
        .replaceAll(RegExp('[^ACGT]'), '');
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.3,
      loop: true,
      summary: '${scene.str('label')}: ${seq.split('').join(' ')}',
      painter: (t, loop) =>
          _DnaPainter(t, loop, accent, seq, scene.str('label')),
    );
  }
}

class _DnaPainter extends SciencePainter {
  _DnaPainter(super.t, super.loop, super.accent, this.seq, this.label);
  final String seq, label;

  String _role(String b) => switch (b) {
    'C' => 'muted',
    'G' => 'positive',
    'T' => 'neutral',
    _ => 'accent',
  };

  void _base(
    Canvas canvas,
    Offset at,
    String b,
    double scale,
    double alpha,
    double r,
  ) {
    drawMark(
      canvas,
      at,
      r * scale,
      _role(b),
      Paint()..color = accent.withValues(alpha: alpha),
    );
    drawMark(
      canvas,
      at,
      r * scale,
      _role(b),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: alpha),
    );
    // letters only when they can be read; otherwise the shape (and the legend) carry the base
    if (r * 1.05 < 11) return;
    paintText(
      canvas,
      b,
      at,
      size: r * 1.05 * scale,
      weight: FontWeight.w700,
      maxLines: 1,
      color: Colors.white.withValues(alpha: alpha),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = seq.length;
    if (n == 0) return;
    final left = 28.0, right = size.width - 28;
    final step = (right - left) / math.max(n - 1, 1);
    final r = math.min(step * 0.42, 13.0);
    final mid = size.height * 0.42, amp = size.height * 0.2;
    for (var i = 0; i < n; i++) {
      final p = part(t, 0.03 * i, 0.4 + 0.03 * i);
      final ph = i * 0.55 + loop * 2 * math.pi;
      final x = left + step * i;
      final y1 = mid + amp * math.sin(ph), y2 = mid - amp * math.sin(ph);
      canvas.drawLine(
        Offset(x, y1),
        Offset(x, y2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35 * p)
          ..strokeWidth = 2,
      );
      // the base nearer the viewer is drawn last
      final front = math.cos(ph) > 0;
      final a = (seq[i], Offset(x, y1)),
          b = (DnaScene.pair[seq[i]]!, Offset(x, y2));
      final order = front ? [b, a] : [a, b];
      for (final e in order) {
        _base(canvas, e.$2, e.$1, p, 1, r);
      }
    }
    paintText(
      canvas,
      label,
      Offset(size.width / 2, size.height * 0.88),
      size: 17,
      weight: FontWeight.w700,
      maxWidth: size.width - 30,
      color: Colors.white.withValues(alpha: t),
    );
    paintText(
      canvas,
      '● A   ■ C   ▲ G   ◆ T',
      Offset(size.width / 2, size.height * 0.97),
      size: 12,
      maxWidth: size.width - 30,
      color: Colors.white.withValues(alpha: 0.7 * t),
    );
  }
}
