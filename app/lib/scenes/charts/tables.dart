import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'charts_common.dart';

/// A small table: a header row underlined in the accent, then plain rows.
class MiniTableScene extends SceneBase {
  const MiniTableScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cols = strings(scene, 'columns');
    final rows = [
      for (final r in objects(scene, 'rows')) strings(Scene0(r), 'cells'),
    ];
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: [
        for (final r in rows)
          [
            for (var i = 0; i < r.length; i++)
              '${i < cols.length ? cols[i] : ''} ${r[i]}',
          ].join(', '),
      ].join('; '),
      child: ChartAnim(
        builder: (context, t) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(cols, header: true),
            Container(height: 3, color: accent),
            for (var i = 0; i < rows.length; i++)
              Opacity(
                opacity: stagger(t, i, rows.length),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    color: i.isOdd
                        ? Colors.white.withValues(alpha: 0.04)
                        : null,
                  ),
                  child: _row(rows[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(List<String> cells, {bool header = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: i == 0 ? 3 : 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                header ? cells[i].toUpperCase() : cells[i],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: header
                    ? body(
                        12,
                        color: Colors.white70,
                        weight: FontWeight.w800,
                      ).copyWith(letterSpacing: 1)
                    : (i == 0 ? labelStyle(16, 1) : valueStyle(16)),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Adapter so a table row (a map) can be read with the same helpers as a scene.
class Scene0 extends Scene {
  Scene0(Map<String, dynamic> data) : super(type: 'row', ms: 0, data: data);
}

/// Numbers in a grid, each cell shaded by its size. The numbers are printed in the cells and the
/// largest one is starred, so the shading never carries the meaning alone.
class HeatGridScene extends SceneBase {
  const HeatGridScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final cols = strings(scene, 'columns');
    final rows = objects(scene, 'rows');
    final scaler = MediaQuery.textScalerOf(context);
    final all = [for (final r in rows) ...numbers(r['values'])];
    return ChartFrame(
      scene: scene,
      accent: accent,
      summary: [
        for (final r in rows)
          '${field(r, 'label')}: ${[for (var i = 0; i < numbers(r['values']).length; i++) '${i < cols.length ? cols[i] : ''} ${fmt(numbers(r['values'])[i])}'].join(', ')}',
      ].join('; '),
      child: ChartAnim(
        builder: (context, t) => SizedBox(
          height: 34.0 + rows.length * 50,
          width: double.infinity,
          child: CustomPaint(
            painter: _HeatPainter(
              cols: cols,
              rows: rows,
              lo: all.isEmpty ? 0 : all.reduce(math.min),
              hi: all.isEmpty ? 1 : all.reduce(math.max),
              accent: accent,
              t: t,
              scaler: scaler,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter({
    required this.cols,
    required this.rows,
    required this.lo,
    required this.hi,
    required this.accent,
    required this.t,
    required this.scaler,
  });
  final List<String> cols;
  final List<Map<String, dynamic>> rows;
  final double lo, hi, t;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final labelW = math.min(88.0, size.width * 0.28);
    final n = math.max(1, cols.length);
    final cw = (size.width - labelW) / n;
    const rh = 50.0, head = 34.0;
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    for (var c = 0; c < cols.length; c++) {
      drawText(
        canvas,
        cols[c],
        Offset(labelW + cw * c + cw / 2, head / 2),
        labelStyle(12, 0.85).copyWith(fontWeight: FontWeight.w700),
        anchor: Alignment.center,
        maxWidth: cw - 4,
        scaler: scaler,
        align: TextAlign.center,
      );
    }
    for (var r = 0; r < rows.length; r++) {
      final y = head + r * rh;
      drawText(
        canvas,
        field(rows[r], 'label'),
        Offset(0, y + rh / 2),
        labelStyle(14, 1),
        anchor: Alignment.centerLeft,
        maxWidth: labelW - 6,
        scaler: scaler,
      );
      final vals = numbers(rows[r]['values']);
      for (var c = 0; c < vals.length && c < n; c++) {
        final k = stagger(t, r * n + c, rows.length * n);
        final f = (vals[c] - lo) / span;
        final rect = Rect.fromLTWH(labelW + cw * c + 2, y + 2, cw - 4, rh - 4);
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
        canvas.drawRRect(
          rr,
          Paint()..color = accent.withValues(alpha: (0.12 + 0.78 * f) * k),
        );
        final top = vals[c] == hi;
        canvas.drawRRect(
          rr,
          Paint()
            ..color = top ? Colors.white : Colors.white24
            ..style = PaintingStyle.stroke
            ..strokeWidth = top ? 2.5 : 1,
        );
        if (k > 0.6) {
          drawText(
            canvas,
            '${top ? '★ ' : ''}${fmt(vals[c])}',
            rect.center,
            valueStyle(14)
                .copyWith(color: f > 0.55 ? Colors.black : Colors.white),
            anchor: Alignment.center,
            maxWidth: cw - 6,
            scaler: scaler,
            align: TextAlign.center,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HeatPainter o) => true;
}
