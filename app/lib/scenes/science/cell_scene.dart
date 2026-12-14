import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A simple outline of a cell or virus with numbered parts, and a legend that names each part.
/// The number (not a colour) links a part in the picture to its legend line.
class CellScene extends SceneBase {
  const CellScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final parts = objs(scene, 'parts');
    final kind = scene.str('kind');
    final rtl = isRtl(context);
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 0.95,
      loop: true,
      summary: l.sciCellSummary(
        parts.length,
        cellKindName(l, kind),
        parts.map((p) => '${p['name']}, ${p['note']}').join('; '),
      ),
      painter: (t, loop) => _CellPainter(t, loop, accent, kind, parts, rtl),
    );
  }
}

/// What a screen reader calls the cell kind (unknown kinds are read as written).
String cellKindName(AppLocalizations l, String kind) => switch (kind) {
  'animal' => l.sciCellAnimal,
  'bacterium' => l.sciCellBacterium,
  'neuron' => l.sciCellNeuron,
  'virus' => l.sciCellVirus,
  '' || 'generic' => l.sciCellGeneric,
  _ => kind.replaceAll('_', ' '),
};

class _CellPainter extends SciencePainter {
  _CellPainter(
    super.t,
    super.loop,
    super.accent,
    this.kind,
    this.parts,
    this.rtl,
  );
  final String kind;
  final List<Map<String, dynamic>> parts;

  /// Right-to-left UI: the legend's numbers sit on the right and its lines are right-aligned.
  final bool rtl;

  void _outline(Canvas canvas, Rect box, Paint fill, Paint stroke) {
    switch (kind) {
      case 'bacterium':
        final rr = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: box.center,
            width: box.width,
            height: box.height * 0.6,
          ),
          Radius.circular(box.height * 0.3),
        );
        canvas.drawRRect(rr, fill);
        canvas.drawRRect(rr, stroke);
      case 'virus':
        final c = box.center, r = box.shortestSide * 0.32;
        for (var i = 0; i < 14; i++) {
          final a = 2 * math.pi * i / 14;
          final p1 = c + Offset(math.cos(a), math.sin(a)) * r,
              p2 = c + Offset(math.cos(a), math.sin(a)) * (r + 16);
          canvas.drawLine(p1, p2, stroke);
          canvas.drawCircle(p2, 4, Paint()..color = Colors.white);
        }
        canvas.drawCircle(c, r, fill);
        canvas.drawCircle(c, r, stroke);
      case 'neuron':
        final c = box.center + Offset(-box.width * 0.18, 0),
            r = box.shortestSide * 0.16;
        for (var i = 0; i < 5; i++) {
          final a = math.pi * 0.55 + i * math.pi * 0.22;
          final tip = c + Offset(math.cos(a), math.sin(a)) * box.width * 0.2;
          canvas.drawLine(c, tip, stroke);
        }
        canvas.drawLine(c, Offset(box.right - 10, box.center.dy), stroke);
        canvas.drawCircle(c, r, fill);
        canvas.drawCircle(c, r, stroke);
      default:
        final oval = Rect.fromCenter(
          center: box.center,
          width: box.width * 0.9,
          height: box.height * 0.8,
        );
        canvas.drawOval(oval, fill);
        canvas.drawOval(oval, stroke);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromLTWH(10, 6, size.width - 20, size.height * 0.48);
    final fill = Paint()..color = accent.withValues(alpha: 0.16 * t);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = accent.withValues(alpha: t)
      ..strokeCap = StrokeCap.round;
    _outline(canvas, box, fill, stroke);
    // inner structure so the outline is not empty: a nucleus / core, and an inner membrane
    final core = kind == 'neuron'
        ? box.center + Offset(-box.width * 0.18, 0)
        : box.center;
    final coreR = kind == 'neuron'
        ? box.shortestSide * 0.07
        : kind == 'virus'
        ? box.shortestSide * 0.12
        : box.shortestSide * 0.15;
    if (kind != 'virus' && kind != 'neuron') {
      final inner = kind == 'bacterium'
          ? RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: box.center,
                width: box.width * 0.88,
                height: box.height * 0.6 * 0.8,
              ),
              Radius.circular(box.height * 0.24),
            )
          : RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: box.center,
                width: box.width * 0.9 * 0.86,
                height: box.height * 0.8 * 0.84,
              ),
              Radius.circular(box.height * 0.34),
            );
      canvas.drawRRect(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: 0.4 * t),
      );
    }
    canvas.drawCircle(
      core,
      coreR * t,
      Paint()..color = accent.withValues(alpha: 0.45 * t),
    );
    canvas.drawCircle(
      core,
      coreR * t,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.7 * t),
    );
    final n = parts.length;
    // numbered markers are spread over the outline in a loose spiral
    for (var i = 0; i < n; i++) {
      final a = 2.4 * i + 0.6;
      final rr = 0.12 + 0.28 * ((i * 0.37) % 1.0);
      final at =
          box.center +
          Offset(
            math.cos(a) * box.width * (0.1 + rr),
            math.sin(a) * box.height * (0.08 + rr * 0.6),
          );
      final p = part(t, 0.12 * i, 0.5 + 0.12 * i);
      final bob = math.sin(loop * 2 * math.pi + i) * 1.5;
      // the part itself (a small blob, shape varies) with its numbered badge beside it
      final blob = Rect.fromCenter(
        center: at + Offset(0, bob),
        width: 24 * p,
        height: (i.isEven ? 14.0 : 22.0) * p,
      );
      final bp = Paint()..color = accent.withValues(alpha: 0.55 * p);
      final bs = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.85 * p);
      if (i % 3 == 2) {
        canvas.drawRect(blob, bp);
        canvas.drawRect(blob, bs);
      } else {
        canvas.drawOval(blob, bp);
        canvas.drawOval(blob, bs);
      }
      final badge = at + Offset(16, -14 + bob);
      canvas.drawCircle(badge, 11 * p, Paint()..color = Colors.white);
      paintText(
        canvas,
        '${i + 1}',
        badge,
        size: 14,
        weight: FontWeight.w700,
        color: inkBlack.withValues(alpha: p),
        maxLines: 1,
      );
    }
    final top = size.height * 0.55;
    final row = (size.height * 0.45 - 6) / math.max(n, 1);
    final numX = rtl ? size.width - 26 : 26.0;
    final textX = rtl ? size.width - 48 : 48.0;
    final textAlign = rtl ? TextAlign.right : TextAlign.left;
    for (var i = 0; i < n; i++) {
      final y = top + row * (i + 0.5);
      final p = part(t, 0.3 + 0.08 * i, 0.7 + 0.08 * i);
      canvas.drawCircle(Offset(numX, y), 11 * p, Paint()..color = Colors.white);
      paintText(
        canvas,
        '${i + 1}',
        Offset(numX, y),
        size: 13,
        weight: FontWeight.w700,
        color: inkBlack,
        maxLines: 1,
      );
      paintText(
        canvas,
        '${parts[i]['name']}',
        Offset(textX, y - (row > 30 ? 8 : 0)),
        size: 14,
        align: textAlign,
        weight: FontWeight.w700,
        maxWidth: size.width - 60,
        maxLines: 1,
        color: Colors.white.withValues(alpha: p),
      );
      if (row > 30) {
        paintText(
          canvas,
          '${parts[i]['note']}',
          Offset(textX, y + 9),
          size: 12,
          align: textAlign,
          maxWidth: size.width - 60,
          maxLines: 1,
          color: Colors.white.withValues(alpha: 0.75 * p),
          weight: FontWeight.w500,
        );
      }
    }
  }
}
