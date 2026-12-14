import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// 2-5 parts in a series loop. Each part has its own drawn symbol and a written label (with its value),
/// and a few dots travel round the loop to show current flowing.
class CircuitScene extends SceneBase {
  const CircuitScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final parts = objs(scene, 'parts');
    String label(Map<String, dynamic> p) =>
        '${p['label']}${p['value'] == null ? '' : ' ${fmtNum(p['value'])}${p['unit'] == null ? '' : ' ${p['unit']}'}'}';
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.1,
      loop: true,
      summary: l.sciCircuitSummary(
        parts.length,
        parts
            .map((p) => '${circuitPartName(l, '${p['kind']}')} ${label(p)}')
            .join(', '),
      ),
      painter: (t, loop) => _CircuitPainter(
        t,
        loop,
        accent,
        [for (final p in parts) '${p['kind']}'],
        [
          // the unit stays on the line of its value (the spoken label keeps a normal space)
          for (final p in parts)
            label(p)
                .replaceFirstMapped(RegExp(r' (\S+)$'), (m) => '\u00A0${m[1]}'),
        ],
      ),
    );
  }
}

/// What a screen reader calls a circuit part (unknown kinds are read as written).
String circuitPartName(AppLocalizations l, String kind) => switch (kind) {
  'resistor' => l.sciPartResistor,
  'capacitor' => l.sciPartCapacitor,
  'inductor' => l.sciPartInductor,
  'battery' => l.sciPartBattery,
  'led' => l.sciPartLed,
  'switch' => l.sciPartSwitch,
  'ground' => l.sciPartGround,
  'opamp' => l.sciPartOpamp,
  _ => kind.replaceAll('_', ' '),
};

class _CircuitPainter extends SciencePainter {
  _CircuitPainter(super.t, super.loop, super.accent, this.kinds, this.labels);
  final List<String> kinds, labels;

  /// A small "+" drawn with lines (not text), so it can be rotated with the symbol.
  void _plus(Canvas canvas, Offset c, Paint p) {
    final q = Paint()
      ..color = p.color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(c + const Offset(-4, 0), c + const Offset(4, 0), q);
    canvas.drawLine(c + const Offset(0, -4), c + const Offset(0, 4), q);
  }

  void _symbol(Canvas canvas, String kind, Offset at, Paint p) {
    switch (kind) {
      case 'resistor':
        final path = Path()..moveTo(at.dx - 24, at.dy);
        for (var i = 0; i < 6; i++) {
          path.lineTo(at.dx - 24 + 8 * (i + 0.5), at.dy + (i.isEven ? -9 : 9));
        }
        path.lineTo(at.dx + 24, at.dy);
        canvas.drawPath(path, p..style = PaintingStyle.stroke);
      case 'capacitor':
        canvas.drawLine(
          at + const Offset(-4, -16),
          at + const Offset(-4, 16),
          p,
        );
        canvas.drawLine(at + const Offset(4, -16), at + const Offset(4, 16), p);
      case 'inductor':
        for (var i = 0; i < 4; i++) {
          canvas.drawArc(
            Rect.fromCenter(
              center: at + Offset(-18 + 12.0 * i + 6, 0),
              width: 12,
              height: 14,
            ),
            math.pi,
            math.pi,
            false,
            p,
          );
        }
      case 'battery':
        canvas.drawLine(
          at + const Offset(-6, -16),
          at + const Offset(-6, 16),
          p,
        );
        canvas.drawLine(at + const Offset(6, -9), at + const Offset(6, 9), p);
        _plus(canvas, at + const Offset(-16, -19), p);
      case 'led':
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 9, at.dy - 12)
            ..lineTo(at.dx - 9, at.dy + 12)
            ..lineTo(at.dx + 9, at.dy)
            ..close(),
          p,
        );
        canvas.drawLine(at + const Offset(9, -12), at + const Offset(9, 12), p);
        canvas.drawLine(
          at + const Offset(2, -17),
          at + const Offset(10, -25),
          p,
        );
      case 'switch':
        canvas.drawLine(
          at + const Offset(-16, 0),
          at + const Offset(12, -14),
          p,
        );
        canvas.drawCircle(at + const Offset(-16, 0), 3, p);
        canvas.drawCircle(at + const Offset(16, 0), 3, p);
      case 'ground':
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(
            at + Offset(-14 + 5.0 * i, 6 * i.toDouble()),
            at + Offset(14 - 5.0 * i, 6 * i.toDouble()),
            p,
          );
        }
      default: // opamp
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 16, at.dy - 18)
            ..lineTo(at.dx - 16, at.dy + 18)
            ..lineTo(at.dx + 18, at.dy)
            ..close(),
          p,
        );
        _plus(canvas, at + const Offset(-9, 9), p);
        canvas.drawLine(
          at + const Offset(-13, -9),
          at + const Offset(-6, -9),
          p..strokeWidth = 2,
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = kinds.length;
    if (n == 0) return;
    final loopRect = Rect.fromLTRB(30, 58, size.width - 30, size.height - 58);
    final wire = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    // points around the loop, 0..1 starting top-left, clockwise; parts sit on the 4 sides in order
    Offset at(double f) {
      final per = loopRect.width * 2 + loopRect.height * 2;
      var d = (f % 1.0) * per;
      if (d < loopRect.width) return loopRect.topLeft + Offset(d, 0);
      d -= loopRect.width;
      if (d < loopRect.height) return loopRect.topRight + Offset(0, d);
      d -= loopRect.height;
      if (d < loopRect.width) return loopRect.bottomRight - Offset(d, 0);
      d -= loopRect.width;
      return loopRect.bottomLeft - Offset(0, d);
    }

    bool vertical(int i) {
      final q = at((i + 0.5) / n);
      return q.dx <= loopRect.left + 1 || q.dx >= loopRect.right - 1;
    }

    // the wire is cut where a part sits (clip, no coloured plate), so symbols stay clean
    final gaps = [
      for (var i = 0; i < n; i++)
        Rect.fromCenter(
          center: at((i + 0.5) / n),
          width: (vertical(i) ? 44 : 60) * part(t, 0.1 * i, 0.5 + 0.1 * i),
          height: (vertical(i) ? 60 : 44) * part(t, 0.1 * i, 0.5 + 0.1 * i),
        ),
    ];
    canvas.save();
    for (final g in gaps) {
      canvas.clipRect(g, clipOp: ClipOp.difference);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(loopRect, const Radius.circular(16)),
      wire,
    );
    canvas.restore();
    final stroke = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < n; i++) {
      final p = part(t, 0.1 * i, 0.5 + 0.1 * i);
      final f = (i + 0.5) / n;
      final pos = at(f);
      if (p > 0.1) {
        // on the vertical sides the symbol is turned to lie along the wire
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        if (vertical(i)) canvas.rotate(math.pi / 2);
        _symbol(
          canvas,
          kinds[i],
          Offset.zero,
          stroke..color = accent.withValues(alpha: p),
        );
        canvas.restore();
      }
      final onRight = pos.dx >= loopRect.right - 1;
      final onLeft = pos.dx <= loopRect.left + 1;
      final onTop = !onRight && !onLeft && pos.dy <= loopRect.center.dy;
      // labels stay off the wire: above / below on the horizontal sides, inside the loop on the
      // vertical ones, each on a dark chip so nothing strikes through the words
      final room = (loopRect.width - 70) / 2;
      paintText(
        canvas,
        labels[i],
        onRight || onLeft ? pos + Offset(onRight ? -38 : 38, 0) : pos,
        away: onRight || onLeft ? null : Offset(0, onTop ? -1 : 1),
        gap: onTop ? 28 : 26,
        size: 13,
        weight: FontWeight.w700,
        align: onRight
            ? TextAlign.right
            : onLeft
            ? TextAlign.left
            : TextAlign.center,
        maxLines: onRight || onLeft ? 3 : 2,
        maxWidth: onRight || onLeft ? room : size.width * 0.42,
        within: Rect.fromLTRB(2, 2, size.width - 2, size.height - 2),
        chip: true,
        color: Colors.white.withValues(alpha: p),
      );
    }
    if (t > 0.8) {
      for (var k = 0; k < 6; k++) {
        final dot = at(loop + k / 6);
        if (gaps.any((g) => g.inflate(2).contains(dot))) continue;
        canvas.drawCircle(dot, 4, Paint()..color = Colors.white);
      }
    }
  }
}
