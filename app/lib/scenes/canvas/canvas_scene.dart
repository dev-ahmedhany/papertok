import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../fit_text.dart';
import '../scene_common.dart';
import 'canvas_model.dart';

/// Free-form scene: primitives placed on a 9x16 grid, each with keyframes. New visuals ship as data.
/// Nothing here carries meaning by colour alone: bars and counters always print their label and number,
/// and positive / negative get a + / − (not an arrow: it could point the wrong way) in front of the label.
class CanvasScene extends SceneBase {
  const CanvasScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) =>
      _CanvasBody(scene: scene, accent: accent);
}

Color roleColor(String role, Color accent) => switch (role) {
  'positive' => const Color(0xFF4ADE80),
  'negative' => const Color(0xFFFB7185),
  'neutral' => Colors.white,
  'muted' => const Color(0x99FFFFFF),
  _ => accent,
};

String roleMark(String role) => switch (role) {
  'positive' => '+ ',
  'negative' => '− ',
  _ => '',
};

/// A number as the scene shows it. A negative one ("-3", "-3%") is wrapped in a left-to-right isolate
/// (invisible, zero width) so its sign stays on its left inside right-to-left (Arabic) text.
String _shownNumber(String s) => s.startsWith('-') ? '\u2066$s\u2069' : s;

class _CanvasBody extends StatefulWidget {
  const _CanvasBody({required this.scene, required this.accent});
  final dynamic scene;
  final Color accent;

  @override
  State<_CanvasBody> createState() => _CanvasBodyState();
}

class _CanvasBodyState extends State<_CanvasBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<Prim> _prims = parsePrims(widget.scene);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // The entrance fits inside the scene's time (70% of it, between 1.2 and 4.5 s).
    final ms = ((widget.scene.ms as int) * 0.7).clamp(1200, 4500).round();
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1; // final frame at once
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String get _label {
    final parts = [for (final p in _prims) p.spoken].where((e) => e.isNotEmpty);
    final caption = widget.scene.str('caption') as String;
    return [caption, ...parts].where((e) => e.isNotEmpty).join('. ');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.scene.str('title') as String;
    // The grid cells are fixed boxes: past x1.25 the text would not fit them (the full text is in
    // the Semantics label anyway).
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25);
    _textScale = scaler.scale(1);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: liveRegion(
        _label,
        Stack(
          children: [
            Glow(
              color: widget.accent,
              alignment: const Alignment(0.8, -0.7),
              size: 360,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 100, 24, 150),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      FitText(title, style: display(26), maxLines: 2),
                    const SizedBox(height: 10),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) => _grid(box.biggest, _c.value),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(Size size, double t) {
    final cw = size.width / gridCols, ch = size.height / gridRows;
    final eased = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final hidden = _collidingText(cw, ch);
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        for (var i = 0; i < _prims.length; i++)
          if (!hidden.contains(i)) _placed(_prims[i], i, cw, ch, t, eased),
      ],
    );
  }

  static bool _hasText(Prim p) =>
      p.kind != 'line' &&
      p.kind != 'arrow' &&
      p.kind != 'icon' &&
      p.kind != 'emoji' &&
      (p.text.isNotEmpty || p.kind == 'counter' || p.kind == 'bar');

  /// Text must never be drawn over other text: a text-bearing primitive whose box overlaps an earlier
  /// one is left out (its words are still in the Semantics label).
  Set<int> _collidingText(double cw, double ch) {
    final kept = <Rect>[];
    final hidden = <int>{};
    for (var i = 0; i < _prims.length; i++) {
      final p = _prims[i];
      if (!_hasText(p)) continue;
      final r = Rect.fromLTWH(p.x * cw, p.y * ch, p.w * cw, p.h * ch);
      if (!_wordsFit(p, r.size)) {
        hidden.add(i);
        continue;
      }
      final inner = r.deflate(2);
      if (kept.any((k) => k.overlaps(inner))) {
        hidden.add(i);
      } else {
        kept.add(r);
      }
    }
    return hidden;
  }

  /// A text primitive whose box cannot hold one line of 12 px text, or whose longest word is wider
  /// than the box even at 12 px, is dropped instead of drawing "TTTT…" stubs (its words stay in the
  /// Semantics label).
  bool _wordsFit(Prim p, Size box) {
    if (p.kind != 'text' && p.kind != 'shape') return true;
    if (p.text.isEmpty) return true;
    final w = p.kind == 'shape' ? box.width * 0.8 : box.width;
    final h = p.kind == 'shape' ? box.height * 0.7 : box.height;
    if (h < _minPx * 1.3 * _textScale) return false;
    return fitFontSize(
          context,
          ['${roleMark(p.role)}${p.text}'],
          display(_minPx, weight: FontWeight.w600),
          w,
          _minPx,
        ) !=
        null;
  }

  Widget _placed(Prim p, int i, double cw, double ch, double t, double eased) {
    final pose = poseAt(p, t, i, _prims.length);
    final isLine = p.kind == 'line' || p.kind == 'arrow';
    final color = roleColor(p.role, widget.accent);
    final Widget child;
    final Rect rect;
    if (isLine) {
      rect = Rect.fromLTWH(0, 0, cw * gridCols, ch * gridRows);
      child = CustomPaint(
        size: rect.size,
        painter: _LinePainter(
          from: Offset(p.x * cw, p.y * ch),
          to: Offset(p.x2! * cw, p.y2! * ch),
          color: color,
          arrow: p.kind == 'arrow',
          dashed: p.role == 'muted',
        ),
      );
    } else {
      rect = Rect.fromLTWH(p.x * cw, p.y * ch, p.w * cw, p.h * ch);
      child = _content(p, rect.size, ch, color, eased);
    }
    var out = Opacity(opacity: pose.opacity.clamp(0.0, 1.0), child: child);
    if (!isLine && pose.scale != 1) {
      out = Opacity(
        opacity: pose.opacity.clamp(0.0, 1.0),
        child: Transform.scale(scale: pose.scale, child: child),
      );
    }
    return Positioned(
      left: rect.left + pose.dx * cw,
      top: rect.top + pose.dy * ch,
      width: rect.width,
      height: rect.height,
      child: out,
    );
  }

  /// Real text never renders under 12 px: long text wraps to the lines the box has, then ellipsizes
  /// (never shrinks, never breaks a word on purpose).
  static const _minPx = 12.0;
  double _textScale = 1;

  /// The grid itself is a drawing and keeps its places in every language; the text inside a box
  /// starts at the box's reading start (its right edge in Arabic).
  Widget _lines(
    String text,
    Size s,
    TextStyle style, {
    TextAlign align = TextAlign.start,
    int? maxLines,
  }) {
    final lines =
        maxLines ??
        math.max(1, (s.height / (style.fontSize! * 1.3 * _textScale)).floor());
    // The shared rule: never split a word, shrink to 12 px, wrap, then ellipsize.
    return FitText(
      text,
      style: style,
      textAlign: align,
      maxLines: lines,
      minSize: _minPx,
    );
  }

  Widget _box(
    Size s,
    Widget child, {
    AlignmentGeometry align = AlignmentDirectional.centerStart,
  }) => SizedBox(
    width: s.width,
    height: s.height,
    child: ClipRect(
      child: OverflowBox(
        alignment: align,
        minHeight: 0,
        maxHeight: double.infinity,
        child: child,
      ),
    ),
  );

  Widget _content(Prim p, Size s, double ch, Color color, double progress) {
    final base = math.max(_minPx, (ch * 0.62).clamp(11.0, 26.0));
    switch (p.kind) {
      case 'text':
        return _box(
          s,
          _lines(
            '${roleMark(p.role)}${p.text}',
            s,
            display(
              base,
              color: p.role == 'accent' ? Colors.white : color,
              weight: FontWeight.w600,
            ),
          ),
        );
      case 'counter':
        final from = p.from ?? 0;
        final v = from + (p.value! - from) * progress;
        final shown = _shownNumber('${formatNumber(v, p.value!)}${p.unit}');
        final big = base * 2.2;
        final labelStyle = body(
          base,
          color: Colors.white.withValues(alpha: 0.9),
        );
        return _box(
          s,
          align: AlignmentDirectional.topStart,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // numbers are never ellipsized: they shrink, but only the number
              SizedBox(
                width: s.width,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(shown, style: display(big, color: color)),
                ),
              ),
              if (p.text.isNotEmpty)
                _lines(
                  '${roleMark(p.role)}${p.text}',
                  Size(s.width, math.max(0, s.height - big * 1.2)),
                  labelStyle,
                ),
            ],
          ),
        );
      case 'bar':
        final full = (p.of == null || p.of == 0) ? p.value! : p.of!;
        final ratio = full == 0 ? 0.0 : (p.value! / full).clamp(0.0, 1.0);
        // the bar takes what the label row leaves, so nothing is cut at the top
        final barH = math.max(
          6.0,
          math.min(ch * 0.5, s.height - base * 1.4 * _textScale - 4),
        );
        return _box(
          s,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FitText(
                      '${roleMark(p.role)}${p.text}',
                      style: body(
                        base,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _shownNumber(
                      '${formatNumber(p.value!, p.value!)}${p.unit}',
                    ),
                    style: display(base, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: barH,
                  child: CustomPaint(
                    painter: _BarPainter(
                      ratio: ratio * progress,
                      color: color,
                      hatch: p.role == 'negative',
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          ),
          align: AlignmentDirectional.topStart,
        );
      case 'shape':
        return CustomPaint(
          painter: _ShapePainter(
            shape: p.shape,
            color: color,
            dashed: p.role == 'muted',
          ),
          child: p.text.isEmpty
              ? null
              : Center(
                  child: _box(
                    Size(s.width * 0.8, s.height * 0.7),
                    _lines(
                      p.text,
                      Size(s.width * 0.8, s.height * 0.7),
                      display(base, weight: FontWeight.w600),
                      align: TextAlign.center,
                    ),
                    align: Alignment.center,
                  ),
                ),
        );
      case 'icon':
        return FittedBox(
          fit: BoxFit.contain,
          child: Icon(iconFor(p.icon), color: color, size: 48),
        );
      case 'emoji':
        return FittedBox(
          fit: BoxFit.contain,
          child: Text(p.emoji, style: const TextStyle(fontSize: 48)),
        );
    }
    return const SizedBox.shrink();
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.ratio, required this.color, required this.hatch});
  final double ratio;
  final Color color;
  final bool hatch;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    final w = size.width * ratio;
    if (w <= 0) return;
    final fill = Rect.fromLTWH(0, 0, w, size.height);
    canvas.drawRect(fill, Paint()..color = color);
    if (hatch) {
      // a pattern as well as a colour, for readers who cannot tell the colours apart
      canvas.save();
      canvas.clipRect(fill);
      final line = Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..strokeWidth = 2;
      for (double x = -size.height; x < w; x += 8) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          line,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.ratio != ratio || o.color != color || o.hatch != hatch;
}

class _ShapePainter extends CustomPainter {
  _ShapePainter({
    required this.shape,
    required this.color,
    required this.dashed,
  });
  final String shape;
  final Color color;
  final bool dashed;

  Path _path(Size s) {
    final r = Rect.fromLTWH(2, 2, s.width - 4, s.height - 4);
    return switch (shape) {
      'circle' => (Path()..addOval(r)),
      'rect' => (Path()..addRect(r)),
      'triangle' =>
        (Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close()),
      'diamond' =>
        (Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close()),
      _ =>
        (Path()
          ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)))),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(size);
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.18));
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    if (!dashed) {
      canvas.drawPath(path, stroke);
      return;
    }
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, math.min(d + 7, m.length)), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_ShapePainter o) =>
      o.shape != shape || o.color != color || o.dashed != dashed;
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.from,
    required this.to,
    required this.color,
    required this.arrow,
    required this.dashed,
  });
  final Offset from, to;
  final Color color;
  final bool arrow, dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final len = (to - from).distance;
    if (len == 0) return;
    final dir = (to - from) / len;
    final end = arrow ? to - dir * 8 : to;
    if (dashed) {
      for (double d = 0; d < len; d += 12) {
        canvas.drawLine(
          from + dir * d,
          from + dir * math.min(d + 7, len),
          paint,
        );
      }
    } else {
      canvas.drawLine(from, end, paint);
    }
    if (arrow) {
      final n = Offset(-dir.dy, dir.dx);
      final head = Path()
        ..moveTo(to.dx, to.dy)
        ..lineTo((to - dir * 14 + n * 7).dx, (to - dir * 14 + n * 7).dy)
        ..lineTo((to - dir * 14 - n * 7).dx, (to - dir * 14 - n * 7).dy)
        ..close();
      canvas.drawPath(head, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) =>
      o.from != from || o.to != to || o.color != color;
}
