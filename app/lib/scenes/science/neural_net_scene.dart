import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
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
      summary: context.l10n.sciNeuralLayers(
        layers.length,
        layers
            .map(
              (l) =>
                  '${l['name']}${l['size'] == null ? '' : ' ${fmtNum(l['size'])}'}',
            )
            .join(', '),
      ),
      painter: (t, loop) => _NetPainter(t, loop, accent, layers),
    );
  }
}

class _NetPainter extends SciencePainter {
  _NetPainter(super.t, super.loop, super.accent, this.layers);
  final List<Map<String, dynamic>> layers;

  static const maxDots = 6;

  /// Largest size (14 down to 12) at which [text] fits [width]; numbers are never cut.
  static double _fit(String text, double width) {
    var s = 14.0;
    while (s > 12 && textWidth(text, s, weight: FontWeight.w700) > width) {
      s -= 1;
    }
    return s;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = layers.length;
    if (n == 0) return;
    final top = size.height * 0.14, bottom = size.height * 0.62;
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
          Offset(x(i), bottom + 21),
          size: 18,
          color: Colors.white.withValues(alpha: 0.7),
        );
      }
      // many layers: names alternate between two rows so each one gets two columns of room
      final stagger = n > 4;
      final colW = size.width * 0.8 / math.max(n - 1, 1);
      paintText(
        canvas,
        '${layers[i]['name']}',
        Offset(x(i), bottom + 46 + (stagger && i.isOdd ? 32 : 0)),
        size: 12,
        maxWidth: stagger ? colW * 2 - 4 : size.width / math.max(n, 2),
        maxLines: 1,
        color: Colors.white.withValues(alpha: p),
      );
      if (layers[i]['size'] != null) {
        paintText(
          canvas,
          fmtNum(layers[i]['size']),
          Offset(x(i), bottom + (stagger ? (i.isOdd ? 94 : 62) : 68)),
          size: _fit(fmtNum(layers[i]['size']), colW - 2),
          color: accent.withValues(alpha: p),
          weight: FontWeight.w700,
        );
      }
    }
  }
}
