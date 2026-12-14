import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// A grid of numbers in brackets. A cell's fill grows with its size, but the number is always written.
class MatrixScene extends SceneBase {
  const MatrixScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final r in objs(scene, 'rows'))
        [
          for (final c in (r['cells'] is List ? r['cells'] as List : const []))
            numOf(c) ?? 0.0,
        ],
    ];
    final l = context.l10n;
    final rowLabels = strs(scene, 'row_labels');
    final colLabels = strs(scene, 'col_labels');
    final cols = rows.isEmpty
        ? 1
        : rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    return ScienceCanvas(
      scene: scene,
      accent: accent,
      aspect: cols / (rows.length + 1.2) * 1.25 < 0.9
          ? 0.9
          : cols / (rows.length + 1.2) * 1.25,
      summary: l.sciMatrixSummary(
        rows.length,
        cols,
        [
          for (var i = 0; i < rows.length; i++)
            '${i < rowLabels.length ? rowLabels[i] : l.sciMatrixRow(i + 1)}: ${rows[i].map(fmtNum).join(', ')}',
        ].join('; '),
      ),
      painter: (t, loop) =>
          _MatrixPainter(t, loop, accent, rows, rowLabels, colLabels, cols),
    );
  }
}

double _width(String text, double size) => (TextPainter(
  text: TextSpan(
    text: text,
    style: body(size, weight: FontWeight.w700),
  ),
  textDirection: TextDirection.ltr,
)..layout()).width;

class _MatrixPainter extends SciencePainter {
  _MatrixPainter(
    super.t,
    super.loop,
    super.accent,
    this.rows,
    this.rowLabels,
    this.colLabels,
    this.cols,
  );
  final List<List<double>> rows;
  final List<String> rowLabels, colLabels;
  final int cols;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty) return;
    final hasRowLabels = rowLabels.isNotEmpty,
        hasColLabels = colLabels.isNotEmpty;
    // room for the longest row-label word (never broken), but not more than a third of the width
    final longestRow = rowLabels
        .expand((l) => l.split(' '))
        .fold<double>(0, (m, w) => math.max(m, textWidth(w, 12)));
    final left = hasRowLabels
        ? (longestRow + 14).clamp(size.width * 0.16, size.width * 0.36)
        : 14.0;
    final top = hasColLabels ? 34.0 : 10.0;
    final gridW = size.width - left - 14, gridH = size.height - top - 10;
    final cw = gridW / cols, ch = gridH / rows.length;
    final maxV = rows
        .expand((r) => r)
        .fold<double>(0.0, (m, v) => v.abs() > m ? v.abs() : m);
    final bracket = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final side in [0, 1]) {
      final x = side == 0 ? left - 4 : left + gridW + 4,
          dx = side == 0 ? 10.0 : -10.0;
      canvas.drawPath(
        Path()
          ..moveTo(x + dx, top)
          ..lineTo(x, top)
          ..lineTo(x, top + gridH)
          ..lineTo(x + dx, top + gridH),
        bracket,
      );
    }
    for (var j = 0; j < colLabels.length && j < cols; j++) {
      paintText(
        canvas,
        colLabels[j],
        Offset(left + cw * (j + 0.5), top - 16),
        size: 12,
        maxWidth: cw,
        color: Colors.white.withValues(alpha: 0.75),
      );
    }
    for (var i = 0; i < rows.length; i++) {
      if (i < rowLabels.length) {
        paintText(
          canvas,
          rowLabels[i],
          Offset(left * 0.5 - 2, top + ch * (i + 0.5)),
          size: 12,
          maxWidth: left - 8,
          color: Colors.white.withValues(alpha: 0.75),
        );
      }
      for (var j = 0; j < rows[i].length; j++) {
        final p = part(t, 0.08 * (i + j), 0.45 + 0.08 * (i + j));
        final rect = Rect.fromLTWH(
          left + cw * j + 3,
          top + ch * i + 3,
          cw - 6,
          ch - 6,
        );
        final k = maxV == 0 ? 0.0 : rows[i][j].abs() / maxV;
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          Paint()..color = accent.withValues(alpha: (0.1 + 0.55 * k) * p),
        );
        // fill height bar too: size, not only shade
        canvas.drawRect(
          Rect.fromLTWH(
            rect.left + 4,
            rect.bottom - 6,
            (rect.width - 8) * k * p,
            3,
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.8 * p),
        );
        // numbers are never cut: the type shrinks (down to 12) until the whole number fits the cell
        final text = '${rows[i][j] < 0 ? '−' : ''}${fmtNum(rows[i][j].abs())}';
        var fs = ch > 54 ? 20.0 : 16.0;
        while (fs > 12 && _width(text, fs) > cw - 6) {
          fs -= 1;
        }
        paintText(
          canvas,
          text,
          rect.center,
          size: fs,
          weight: FontWeight.w700,
          maxWidth: math.max(cw - 8, _width(text, fs)),
          maxLines: 1,
          color: Colors.white.withValues(alpha: p),
        );
      }
    }
  }
}
