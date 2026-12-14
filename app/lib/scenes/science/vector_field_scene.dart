import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A grid of arrows that show which way something flows. Arrow direction is the meaning, so the
/// picture reads the same without colour. The kind and label are always written.
class VectorFieldScene extends SceneBase {
  const VectorFieldScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = scene.str('field');
    final strength = scene.data['strength'] == null
        ? null
        : l.sciStrength(fmtNum(scene.data['strength']));
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.0,
      loop: true,
      summary:
          '${l.sciFieldSummary(fieldName(l, kind), scene.str('label'))}${strength == null ? '' : ', $strength'}',
      painter: (t, loop) =>
          _FieldPainter(t, loop, accent, kind, scene.str('label'), strength),
    );
  }
}

/// What a screen reader calls the kind of field (unknown kinds are read as written).
String fieldName(AppLocalizations l, String kind) => switch (kind) {
  'rotation' => l.sciFieldRotation,
  'source' => l.sciFieldSource,
  'sink' => l.sciFieldSink,
  'saddle' => l.sciFieldSaddle,
  'shear' => l.sciFieldShear,
  'uniform' => l.sciFieldUniform,
  '' => l.sciFieldOther,
  _ => kind.replaceAll('_', ' '),
};

class _FieldPainter extends SciencePainter {
  _FieldPainter(
    super.t,
    super.loop,
    super.accent,
    this.kind,
    this.label,
    this.strength,
  );
  final String kind, label;

  /// The localized "strength 3" label, or null.
  final String? strength;

  /// direction at (x, y) in -1..1 (y up)
  Offset vec(double x, double y) {
    switch (kind) {
      case 'source':
        return Offset(x, y);
      case 'sink':
        return Offset(-x, -y);
      case 'saddle':
        return Offset(x, -y);
      case 'shear':
        return Offset(y, 0);
      case 'uniform':
        return const Offset(1, 0.35);
      default:
        return Offset(-y, x); // rotation
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const n = 7;
    final area = Rect.fromLTWH(14, 10, size.width - 28, size.height - 70);
    final cell = math.min(area.width, area.height) / n;
    final origin = area.center - Offset(cell * n / 2, cell * n / 2);
    final pulse = 0.85 + 0.15 * math.sin(loop * 2 * math.pi);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final gx = (i - (n - 1) / 2) / ((n - 1) / 2),
            gy = ((n - 1) / 2 - j) / ((n - 1) / 2);
        var v = vec(gx, gy);
        final m = v.distance;
        if (m < 0.001) {
          canvas.drawCircle(
            origin + Offset((i + 0.5) * cell, (j + 0.5) * cell),
            3.5,
            Paint()..color = Colors.white,
          );
          continue;
        }
        final dir = Offset(v.dx, -v.dy) / m; // screen y is down
        final len =
            cell *
            0.78 *
            (kind == 'uniform' || kind == 'rotation'
                ? 0.7
                : (0.35 + 0.65 * m.clamp(0, 1))) *
            part(t, 0.02 * (i + j), 0.4 + 0.02 * (i + j)) *
            pulse;
        final mid = origin + Offset((i + 0.5) * cell, (j + 0.5) * cell);
        final a = mid - dir * len / 2, b = mid + dir * len / 2;
        final p = Paint()
          ..color = accent
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(a, b, p);
        final side = Offset(-dir.dy, dir.dx);
        canvas.drawPath(
          Path()
            ..moveTo(b.dx, b.dy)
            ..lineTo((b - dir * 9 + side * 5).dx, (b - dir * 9 + side * 5).dy)
            ..lineTo((b - dir * 9 - side * 5).dx, (b - dir * 9 - side * 5).dy)
            ..close(),
          Paint()..color = Colors.white,
        );
      }
    }
    paintText(
      canvas,
      label,
      Offset(size.width / 2, size.height - 38),
      size: 16,
      weight: FontWeight.w700,
      maxWidth: size.width - 30,
      color: Colors.white.withValues(alpha: t),
    );
    final strength = this.strength;
    if (strength != null) {
      paintText(
        canvas,
        strength,
        Offset(size.width / 2, size.height - 12),
        size: 14,
        maxWidth: size.width - 30,
        color: Colors.white.withValues(alpha: 0.8 * t),
      );
    }
  }
}
