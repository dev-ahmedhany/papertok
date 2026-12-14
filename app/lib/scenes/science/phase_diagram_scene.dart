import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// Axes split into 2-4 labelled regions. Each region has its own hatch pattern AND its name written
/// in it; an optional marker (a diamond) shows where the case studied sits.
class PhaseDiagramScene extends SceneBase {
  const PhaseDiagramScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final regions = strs(scene, 'regions');
    final marker = scene.str('marker_label'), mr = scene.str('marker_region');
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.15,
      summary:
          '${context.l10n.sciPhaseSummary(scene.str('y_label'), scene.str('x_label'), regions.join(', '))}${marker.isEmpty ? '' : '. ${context.l10n.sciPhaseMarker(marker, mr)}'}',
      painter: (t, loop) => _PhasePainter(
        t,
        loop,
        accent,
        regions,
        scene.str('x_label'),
        scene.str('y_label'),
        marker,
        mr,
      ),
    );
  }
}

class _PhasePainter extends SciencePainter {
  _PhasePainter(
    super.t,
    super.loop,
    super.accent,
    this.regions,
    this.xl,
    this.yl,
    this.marker,
    this.mr,
  );
  final List<String> regions;
  final String xl, yl, marker, mr;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromLTRB(44, 12, size.width - 14, size.height - 44);
    final n = regions.length;
    if (n == 0) return;
    final w = box.width / n;
    for (var i = 0; i < n; i++) {
      final rect = Rect.fromLTWH(
        box.left + w * i,
        box.top,
        w * part(t, 0.1 * i, 0.5 + 0.1 * i),
        box.height,
      );
      canvas.save();
      canvas.clipRect(rect);
      canvas.drawRect(
        rect,
        Paint()..color = accent.withValues(alpha: 0.12 + 0.07 * i),
      );
      final hatch = Paint()
        ..color = accent.withValues(alpha: 0.5)
        ..strokeWidth = 2;
      // pattern per region: diagonal /, diagonal \, dots, none
      switch (i % 4) {
        case 0:
          for (double x = -box.height; x < w; x += 14) {
            canvas.drawLine(
              Offset(rect.left + x, box.bottom),
              Offset(rect.left + x + box.height, box.top),
              hatch,
            );
          }
        case 1:
          for (double x = 0; x < w + box.height; x += 14) {
            canvas.drawLine(
              Offset(rect.left + x, box.bottom),
              Offset(rect.left + x - box.height, box.top),
              hatch,
            );
          }
        case 2:
          for (double x = 8; x < w; x += 16) {
            for (double y = 8; y < box.height; y += 16) {
              canvas.drawCircle(Offset(rect.left + x, box.top + y), 2, hatch);
            }
          }
      }
      canvas.restore();
      if (i > 0) {
        canvas.drawLine(
          Offset(box.left + w * i, box.top),
          Offset(box.left + w * i, box.bottom),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7)
            ..strokeWidth = 2,
        );
      }
      // header: shrink (down to 12) until the longest word fits; if it still does not, write it
      // upright along the region instead of breaking the word
      final longest = regions[i]
          .split(' ')
          .map((word) => textWidth(word, 12, weight: FontWeight.w700))
          .reduce(math.max);
      final alpha = part(t, 0.4, 0.8);
      if (longest <= w - 8) {
        var fs = 15.0;
        while (fs > 12 &&
            regions[i]
                    .split(' ')
                    .map((word) => textWidth(word, fs, weight: FontWeight.w700))
                    .reduce(math.max) >
                w - 8) {
          fs -= 1;
        }
        paintText(
          canvas,
          regions[i],
          Offset(box.left + w * (i + 0.5), box.top + 24),
          size: fs,
          weight: FontWeight.w700,
          maxWidth: w - 8,
          chip: true,
          color: Colors.white.withValues(alpha: alpha),
        );
      } else {
        canvas.save();
        canvas.translate(box.left + w * (i + 0.5), box.top + 8);
        canvas.rotate(math.pi / 2);
        paintText(
          canvas,
          regions[i],
          const Offset(0, 0),
          size: 14,
          weight: FontWeight.w700,
          maxLines: 1,
          align: TextAlign.left,
          maxWidth: box.height * 0.5,
          chip: true,
          color: Colors.white.withValues(alpha: alpha),
        );
        canvas.restore();
      }
    }
    final axis = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5;
    canvas.drawLine(box.bottomLeft, box.bottomRight, axis);
    canvas.drawLine(box.bottomLeft, box.topLeft, axis);
    paintText(
      canvas,
      xl,
      Offset(box.center.dx, size.height - 14),
      size: 14,
      maxWidth: box.width,
      color: Colors.white.withValues(alpha: 0.85),
    );
    canvas.save();
    canvas.translate(14, box.center.dy);
    canvas.rotate(-1.5708);
    paintText(
      canvas,
      yl,
      Offset.zero,
      size: 14,
      maxWidth: box.height,
      color: Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
    final idx = regions.indexOf(mr);
    if (marker.isNotEmpty && idx >= 0 && t > 0.7) {
      final at = Offset(box.left + w * (idx + 0.5), box.center.dy + 22);
      drawMark(canvas, at, 12, 'neutral', Paint()..color = Colors.white);
      drawMark(canvas, at, 6, 'neutral', Paint()..color = accent);
      paintText(
        canvas,
        marker,
        at,
        away: const Offset(0, 1),
        gap: 16,
        size: 14,
        weight: FontWeight.w700,
        maxLines: 3,
        maxWidth: math.min(box.width * 0.7, math.max(w, 110)),
        within: box.deflate(4),
        chip: true,
        color: Colors.white,
      );
    }
  }
}
