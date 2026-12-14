import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// Atoms as labelled discs joined by bonds, laid out as a chain, a ring or a star. Elements are told
/// apart by their written symbol (and disc size), never by colour alone.
class MoleculeScene extends SceneBase {
  const MoleculeScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final atoms = strs(scene, 'atoms');
    final layout = scene.str('layout');
    final formula = scene.str('formula');
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: 1.2,
      loop: true,
      summary:
          '${formula.isEmpty ? '' : '$formula: '}${moleculeLayout(context.l10n, layout, atoms.length, atoms.join(', '))}',
      painter: (t, loop) =>
          _MolPainter(t, loop, accent, atoms, layout, formula),
    );
  }
}

/// "6 atoms in a ring: C, C, …" for a screen reader.
String moleculeLayout(
  AppLocalizations l,
  String layout,
  int count,
  String atoms,
) => switch (layout) {
  'chain' => l.sciMoleculeChain(count, atoms),
  'ring' => l.sciMoleculeRing(count, atoms),
  'star' => l.sciMoleculeStar(count, atoms),
  _ => l.sciMoleculeAtoms(count, atoms),
};

class _MolPainter extends SciencePainter {
  _MolPainter(
    super.t,
    super.loop,
    super.accent,
    this.atoms,
    this.layout,
    this.formula,
  );
  final List<String> atoms;
  final String layout, formula;

  @override
  void paint(Canvas canvas, Size size) {
    final n = atoms.length;
    if (n == 0) return;
    final area = Rect.fromLTWH(
      10,
      10,
      size.width - 20,
      size.height - (formula.isEmpty ? 20 : 64),
    );
    final c = area.center;
    final pts = <Offset>[];
    final bonds = <List<int>>[];
    final half = math.min(area.width, area.height) / 2;
    // atom size: as large as fits (max 30) without touching the neighbours or the edge of the area
    double fit(int around, double spacingK) {
      final r0 = half - 34;
      final spacing = 2 * r0 * math.sin(math.pi / math.max(around, 3));
      return (spacing * spacingK).clamp(13.0, 30.0);
    }

    var disc = 30.0;
    switch (layout) {
      case 'ring':
        disc = fit(n, 0.42);
        final r = half - disc - 5;
        for (var i = 0; i < n; i++) {
          final a = -math.pi / 2 + 2 * math.pi * i / n;
          pts.add(c + Offset(math.cos(a), math.sin(a)) * r);
          bonds.add([i, (i + 1) % n]);
        }
      case 'star':
        disc = fit(n - 1, 0.42);
        final r = half - disc * 1.15 - 5;
        pts.add(c);
        for (var i = 1; i < n; i++) {
          final a = -math.pi / 2 + 2 * math.pi * (i - 1) / (n - 1);
          pts.add(c + Offset(math.cos(a), math.sin(a)) * r);
          bonds.add([0, i]);
        }
      default: // chain: a gentle zig-zag
        disc = math.min(area.width / (n * 1.3), 30.0);
        final step = (area.width - 2 * disc - 8) / math.max(n - 1, 1);
        for (var i = 0; i < n; i++) {
          pts.add(
            Offset(
              area.left + disc + 4 + step * i,
              c.dy + (i.isEven ? -1 : 1) * area.height * 0.12,
            ),
          );
          if (i > 0) bonds.add([i - 1, i]);
        }
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < bonds.length; k++) {
      final p = part(t, 0.1 + 0.04 * k, 0.55 + 0.04 * k);
      canvas.drawLine(
        pts[bonds[k][0]],
        Offset.lerp(pts[bonds[k][0]], pts[bonds[k][1]], p)!,
        line,
      );
    }
    for (var i = 0; i < n; i++) {
      final p = part(t, 0.04 * i, 0.4 + 0.04 * i);
      final wobble = Offset(
        math.sin(loop * 2 * math.pi + i) * 1.6,
        math.cos(loop * 2 * math.pi + i * 1.3) * 1.6,
      );
      final at = pts[i] + wobble;
      final hub = layout == 'star' && i == 0;
      final r = disc * (hub ? 1.15 : 1.0) * p;
      canvas.drawCircle(
        at,
        r,
        Paint()..color = accent.withValues(alpha: hub ? 1 : 0.8),
      );
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white,
      );
      paintText(
        canvas,
        atoms[i],
        at,
        size: math.max(12, disc * 0.85),
        weight: FontWeight.w700,
        maxLines: 1,
        maxWidth: math.max(disc * 2, 30),
        color: Colors.white.withValues(alpha: p),
      );
    }
    if (formula.isNotEmpty) {
      paintText(
        canvas,
        formula,
        Offset(size.width / 2, size.height - 24),
        size: 24,
        weight: FontWeight.w700,
        maxWidth: size.width - 20,
        color: Colors.white.withValues(alpha: t),
      );
    }
  }
}
