import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../scene_common.dart';
import 'canvas_model.dart';

/// Free-form scene: primitives placed on a 9x16 grid, each with keyframes. New visuals ship as data.
/// Nothing here carries meaning by colour alone: bars and counters always print their label and number,
/// and positive / negative get a ▲ / ▼ in front of the label.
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
  'positive' => '▲ ',
  'negative' => '▼ ',
  _ => '',
};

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
    return liveRegion(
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
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(title, style: display(26), maxLines: 1),
                    ),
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
    );
  }

  Widget _grid(Size size, double t) {
    final cw = size.width / gridCols, ch = size.height / gridRows;
    final eased = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        for (var i = 0; i < _prims.length; i++)
          _placed(_prims[i], i, cw, ch, t, eased),
      ],
    );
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

  Widget _fit(Size s, Widget child, {Alignment align = Alignment.centerLeft}) =>
      SizedBox(
        width: s.width,
        height: s.height,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align,
          child: SizedBox(width: s.width, child: child),
        ),
      );

  Widget _content(Prim p, Size s, double ch, Color color, double progress) {
    final base = (ch * 0.62).clamp(11.0, 26.0);
    switch (p.kind) {
      case 'text':
        return _fit(
          s,
          Text(
            '${roleMark(p.role)}${p.text}',
            style: display(
              base,
              color: p.role == 'accent' ? Colors.white : color,
              weight: FontWeight.w600,
            ),
          ),
        );
      case 'counter':
        final from = p.from ?? 0;
        final v = from + (p.value! - from) * progress;
        final shown = '${formatNumber(v, p.value!)}${p.unit}';
        return _fit(
          s,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(shown, style: display(base * 2.2, color: color)),
              if (p.text.isNotEmpty)
                Text(
                  '${roleMark(p.role)}${p.text}',
                  style: body(
                    base,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
        );
      case 'bar':
        final full = (p.of == null || p.of == 0) ? p.value! : p.of!;
        final ratio = full == 0 ? 0.0 : (p.value! / full).clamp(0.0, 1.0);
        return _fit(
          s,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${roleMark(p.role)}${p.text}',
                      style: body(
                        base * 0.8,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${formatNumber(p.value!, p.value!)}${p.unit}',
                    style: display(base * 0.9, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: math.max(8, ch * 0.5),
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
                  child: _fit(
                    Size(s.width * 0.8, s.height * 0.6),
                    Text(
                      p.text,
                      style: display(base, weight: FontWeight.w600),
                      textAlign: TextAlign.center,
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
