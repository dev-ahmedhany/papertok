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
      for (final r in objects(scene, 'rows'))
        [
          for (final (i, c) in strings(Scene0(r), 'cells').indexed)
            // a short value stays on one line: "9 min" is not split into "9" and "min"
            i > 0 && c.length <= 14 ? c.replaceAll(' ', '\u00A0') : c,
        ],
    ];
    final scaler = MediaQuery.textScalerOf(context);
    return ChartFrame(
      dense: rows.length > 4,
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
        builder: (context, t) => LayoutBuilder(
          builder: (context, box) {
            final widths = _widths(box.maxWidth - 8, cols, rows, scaler);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _row(cols, widths, header: true),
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
                      child: _row(rows[i], widths),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static TextStyle _headStyle() => body(
    12,
    color: Colors.white70,
    weight: FontWeight.w800,
  ).copyWith(letterSpacing: 1);

  TextStyle _cellStyle(int i, bool header) =>
      header ? _headStyle() : (i == 0 ? labelStyle(16, 1) : valueStyle(16));

  /// Column widths from the text itself: each column gets at least its longest word (so no word is
  /// ever broken in the middle), the rest of the width is shared by how much more text a column has.
  List<double> _widths(
    double total,
    List<String> cols,
    List<List<String>> rows,
    TextScaler scaler,
  ) {
    final n = [cols.length, for (final r in rows) r.length].reduce(math.max);
    final minW = List<double>.filled(n, 0), want = List<double>.filled(n, 0);
    void see(List<String> cells, bool header) {
      for (var i = 0; i < cells.length; i++) {
        final text = header ? cells[i].toUpperCase() : cells[i];
        final st = _cellStyle(i, header);
        for (final w in text.split(RegExp(r'[ \t\n]+'))) {
          minW[i] = math.max(minW[i], textWidth(w, st, scaler));
        }
        want[i] = math.max(want[i], textWidth(text, st, scaler));
      }
    }

    see(cols, true);
    for (final r in rows) {
      see(r, false);
    }
    const pad = 6.0 + 8;
    final mins = [for (final m in minW) m + pad];
    final wants = [
      for (var i = 0; i < n; i++) math.max(want[i] + pad, mins[i]),
    ];
    if (wants.fold(0.0, (a, b) => a + b) <= total) {
      final extra = (total - wants.fold(0.0, (a, b) => a + b)) / n;
      return [for (final w in wants) w + extra];
    }
    final minSum = mins.fold(0.0, (a, b) => a + b);
    if (minSum >= total) {
      return [for (final m in mins) m * total / minSum];
    }
    final room = total - minSum;
    final more = [for (var i = 0; i < n; i++) wants[i] - mins[i]];
    final moreSum = more.fold(0.0, (a, b) => a + b);
    return [for (var i = 0; i < n; i++) mins[i] + room * more[i] / moreSum];
  }

  Widget _row(List<String> cells, List<double> widths, {bool header = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < cells.length && i < widths.length; i++)
              SizedBox(
                width: widths[i] - (i == 0 ? 0 : 0),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    header ? cells[i].toUpperCase() : cells[i],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _cellStyle(i, header),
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
      dense: rows.length > 4,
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
    final rowStyle = labelStyle(14, 1);
    final headStyle = labelStyle(
      12,
      0.95,
    ).copyWith(fontWeight: FontWeight.w700);
    // the row-label column is as wide as the longest label needs, but at most 40% of the chart
    final longest = rows.isEmpty
        ? 0.0
        : rows
              .map((r) => textWidth(field(r, 'label'), rowStyle, scaler))
              .reduce(math.max);
    final n = math.max(1, cols.length);
    // numbers come first: the label column gives way (down to 48px) until every value fits its cell
    final widest = rows.isEmpty
        ? 0.0
        : rows
              .expand((r) => numbers(r['values']))
              .map((v) => textWidth(fmt(v), valueStyle(12), scaler))
              .fold(0.0, math.max);
    final labelW = math.min(
      math.max(56.0, size.width - n * (widest + 12)),
      math.min(size.width * 0.4, math.max(56.0, longest + 10)),
    );
    final cw = (size.width - labelW) / n;
    const rh = 50.0, head = 34.0;
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    // column titles: every n-th when they do not fit side by side
    final headStep = thinStep(
      cols.isEmpty
          ? 0
          : cols.map((c) => textWidth(c, headStyle, scaler)).reduce(math.max),
      cw,
      gap: 4,
    );
    for (var c = 0; c < cols.length; c++) {
      if (!showLabel(c, cols.length, headStep)) continue;
      drawText(
        canvas,
        cols[c],
        Offset(labelW + cw * c + cw / 2, head / 2),
        headStyle,
        anchor: Alignment.center,
        maxWidth: math.min(
          cw * headStep - 4,
          2 *
              math.min(
                labelW + cw * c + cw / 2,
                size.width - (labelW + cw * c + cw / 2),
              ),
        ),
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
        rowStyle,
        anchor: Alignment.centerLeft,
        maxWidth: labelW - 6,
        scaler: scaler,
        fit: true,
      );
      final vals = numbers(rows[r]['values']);
      for (var c = 0; c < vals.length && c < n; c++) {
        final k = stagger(t, r * n + c, rows.length * n);
        final f = (vals[c] - lo) / span;
        final rect = Rect.fromLTWH(labelW + cw * c + 2, y + 2, cw - 4, rh - 4);
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
        final shade = accent.withValues(alpha: (0.12 + 0.78 * f) * k);
        canvas.drawRRect(rr, Paint()..color = shade);
        final top = vals[c] == hi;
        canvas.drawRRect(
          rr,
          Paint()
            ..color = top ? Colors.white : Colors.white24
            ..style = PaintingStyle.stroke
            ..strokeWidth = top ? 2.5 : 1,
        );
        if (k > 0.6) {
          // ink chosen by contrast against the cell as it is really painted
          final ink = inkOn(Color.alphaBlend(shade, inkBlack));
          final style = valueStyle(14).copyWith(color: ink);
          // "★ 1,234.5", or just the number when the star does not fit: the starred cell also has
          // its heavier border, so it stays marked
          // then the number without its thousands commas, then a short form ("1k"): never cut
          final starred = '${top ? '★ ' : ''}${fmt(vals[c])}';
          final small = style.copyWith(fontSize: 12);
          final text = [starred, fmt(vals[c]), fmt(vals[c]).replaceAll(',', '')]
              .firstWhere(
                (o) => textWidth(o, small, scaler) <= cw - 8,
                orElse: () => abbr(vals[c]),
              );
          drawText(
            canvas,
            text,
            rect.center,
            style,
            anchor: Alignment.center,
            maxWidth: cw - 6,
            scaler: scaler,
            align: TextAlign.center,
            fit: true,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HeatPainter o) => true;
}
