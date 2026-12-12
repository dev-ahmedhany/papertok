import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../scene_common.dart';
import 'science_common.dart';

/// Layers of neurons joined by connections; a signal pulse runs left to right. Layer names and
/// sizes are always written under the picture of each layer.
class NeuralNetScene extends SceneBase {
  const NeuralNetScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final layers = objs(scene, 'layers');
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.2,
      loop: true,
      summary:
          '${layers.length} layers: ${layers.map((l) => '${l['name']}${l['size'] == null ? '' : ' ${fmtNum(l['size'])}'}').join(', ')}',
      painter: (t, loop) => _NetPainter(t, loop, accent, layers),
    );
  }
}

class _NetPainter extends SciencePainter {
  _NetPainter(super.t, super.loop, super.accent, this.layers);
  final List<Map<String, dynamic>> layers;

  static const maxDots = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final n = layers.length;
    if (n == 0) return;
    final top = size.height * 0.16, bottom = size.height * 0.74;
    double x(int i) => size.width * (0.1 + 0.8 * (n == 1 ? 0.5 : i / (n - 1)));
    int dots(int i) {
      final s = numOf(layers[i]['size']);
      return s == null ? 4 : s.clamp(1, maxDots).toInt();
    }

    Offset dot(int i, int j) {
      final k = dots(i);
      final y = k == 1
          ? (top + bottom) / 2
          : top + (bottom - top) * j / (k - 1);
      return Offset(x(i), y);
    }

    final lines = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 1.2;
    for (var i = 0; i + 1 < n; i++) {
      final p = part(t, 0.1 + 0.12 * i, 0.5 + 0.12 * i);
      for (var a = 0; a < dots(i); a++) {
        for (var b = 0; b < dots(i + 1); b++) {
          canvas.drawLine(
            dot(i, a),
            Offset.lerp(dot(i, a), dot(i + 1, b), p)!,
            lines,
          );
        }
      }
    }
    // the signal: a bright band moving across the layers
    final front = loop * (n + 0.5) - 0.25;
    for (var i = 0; i < n; i++) {
      final lit = (1 - (i - front).abs()).clamp(0.0, 1.0);
      final p = part(t, 0.05 * i, 0.4 + 0.05 * i);
      for (var j = 0; j < dots(i); j++) {
        final at = dot(i, j);
        canvas.drawCircle(
          at,
          11 * p,
          Paint()..color = accent.withValues(alpha: 0.25 + 0.55 * lit),
        );
        canvas.drawCircle(
          at,
          11 * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withValues(alpha: 0.85 * p),
        );
      }
      if (numOf(layers[i]['size']) != null &&
          numOf(layers[i]['size'])! > maxDots) {
        paintText(
          canvas,
          '⋮',
          Offset(x(i), bottom + 12),
          size: 18,
          color: Colors.white.withValues(alpha: 0.7),
        );
      }
      paintText(
        canvas,
        '${layers[i]['name']}',
        Offset(x(i), size.height * 0.84),
        size: n > 4 ? 11.5 : 13,
        maxWidth: size.width / math.max(n, 2) * 1.0,
        color: Colors.white.withValues(alpha: p),
      );
      if (layers[i]['size'] != null) {
        paintText(
          canvas,
          fmtNum(layers[i]['size']),
          Offset(x(i), size.height * 0.94),
          size: 14,
          color: accent.withValues(alpha: p),
          weight: FontWeight.w700,
        );
      }
    }
  }
}
