import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';

// ---- tolerant readers: a missing or odd field gives a default, never an exception -------------

double dbl(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

List<Map<String, dynamic>> objects(Scene s, String key) => s.data[key] is List
    ? [
        for (final e in s.data[key] as List)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

List<String> strings(Scene s, String key) => s.data[key] is List
    ? [for (final e in s.data[key] as List) '$e']
    : const [];

List<double> numbers(Object? v) =>
    v is List ? [for (final e in v) dbl(e)] : const [];

String field(Map<String, dynamic> m, String key) => '${m[key] ?? ''}';

// ---- number formatting ------------------------------------------------------------------------

/// 98.5 -> "98.5", 12.0 -> "12", 1234567 -> "1,234,567" (keeps the precision the paper gave).
String fmt(Object? v) {
  if (v is! num) return '$v';
  var s = v == v.roundToDouble() && v.abs() < 1e15
      ? v.round().toString()
      : '$v';
  final neg = s.startsWith('-');
  if (neg) s = s.substring(1);
  final dot = s.indexOf('.');
  var whole = dot < 0 ? s : s.substring(0, dot);
  final rest = dot < 0 ? '' : s.substring(dot);
  if (whole.length > 3 && !whole.contains('e')) {
    final b = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
      b.write(whole[i]);
    }
    whole = b.toString();
  }
  return '${neg ? '-' : ''}$whole$rest';
}

/// "98.5" + "%" -> "98.5%"; "3" + "days" -> "3 days".
String withUnit(String text, String unit) =>
    unit.isEmpty ? text : (unit == '%' ? '$text%' : '$text $unit');

String valueText(Object? v, String unit) => withUnit(fmt(v), unit);

/// 'up', 'down' or 'flat'. Drawn as a triangle (see [arrowIcon]): a shape that says the direction without
/// colour, and without relying on a font having the ▲ ▼ glyphs.
String arrowFor(double from, double to) =>
    to > from ? 'up' : (to < from ? 'down' : 'flat');

/// Paints a triangle pointing up, down or (flat) right, centred on [c], [s] px tall.
void paintArrow(Canvas canvas, Offset c, double s, String dir, Paint paint) {
  final h = s / 2;
  final path = Path();
  switch (dir) {
    case 'up':
      path
        ..moveTo(c.dx, c.dy - h)
        ..lineTo(c.dx + h, c.dy + h)
        ..lineTo(c.dx - h, c.dy + h);
    case 'down':
      path
        ..moveTo(c.dx, c.dy + h)
        ..lineTo(c.dx + h, c.dy - h)
        ..lineTo(c.dx - h, c.dy - h);
    default:
      path
        ..moveTo(c.dx + h, c.dy)
        ..lineTo(c.dx - h, c.dy - h)
        ..lineTo(c.dx - h, c.dy + h);
  }
  canvas.drawPath(path..close(), paint);
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.dir, this.color);
  final String dir;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => paintArrow(
    canvas,
    size.center(Offset.zero),
    size.height * 0.9,
    dir,
    Paint()..color = color,
  );
  @override
  bool shouldRepaint(_ArrowPainter o) => o.dir != dir || o.color != color;
}

Widget arrowIcon(String dir, double size, Color color) => SizedBox(
  width: size,
  height: size,
  child: CustomPaint(painter: _ArrowPainter(dir, color)),
);

String directionWord(String dir) =>
    dir == 'up' ? 'up' : (dir == 'down' ? 'down' : 'unchanged');

// ---- motion -----------------------------------------------------------------------------------

/// Runs 0 -> 1 once (after a short delay), or shows the final frame at once with reduced motion.
class ChartAnim extends StatefulWidget {
  const ChartAnim({super.key, required this.builder, this.ms = 1300});
  final Widget Function(BuildContext context, double t) builder;
  final int ms;

  @override
  State<ChartAnim> createState() => _ChartAnimState();
}

class _ChartAnimState extends State<ChartAnim>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.ms),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      // a short pause, then an ease-out
      final raw = ((_c.value - 0.12) / 0.88).clamp(0.0, 1.0);
      return widget.builder(context, Curves.easeOutCubic.transform(raw));
    },
  );
}

/// Part of [t] for the i-th of n items, so items appear one after another.
double stagger(double t, int i, int n) =>
    (t * (1 + 0.18 * n) - 0.18 * i).clamp(0.0, 1.0);

// ---- the frame every chart shares -------------------------------------------------------------

/// Glow, a title, the chart, the caption. ONE screen-reader label: title + caption + a summary of the
/// numbers ("Ours 98.5, Baseline 62.5"). The scene shrinks to fit rather than overflow.
class ChartFrame extends StatelessWidget {
  const ChartFrame({
    super.key,
    required this.scene,
    required this.accent,
    required this.summary,
    required this.child,
    this.title,
    this.maxWidth = 520,
  });
  final Scene scene;
  final Color accent;
  final String summary;
  final Widget child;
  final String? title;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final head = title ?? scene.str('title');
    final caption = scene.str('caption');
    final label = [
      head,
      caption,
      summary,
    ].where((e) => e.isNotEmpty).join('. ');
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: liveRegion(
        label,
        Stack(
          children: [
            Glow(color: accent, alignment: const Alignment(0.7, -0.7)),
            SceneBody(
              align: Alignment.center,
              child: ExcludeSemantics(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (head.isNotEmpty) ...[
                          Text(head, style: display(26)),
                          const SizedBox(height: 18),
                        ],
                        child,
                        if (caption.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            caption,
                            style: body(
                              16,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- painting helpers -------------------------------------------------------------------------

/// Draws [text] so that its [anchor] point sits at [at] (Alignment.center = centred on the point).
Size drawText(
  Canvas canvas,
  String text,
  Offset at,
  TextStyle style, {
  Alignment anchor = Alignment.topLeft,
  double maxWidth = 160,
  TextAlign align = TextAlign.left,
  TextScaler scaler = TextScaler.noScaling,
  bool fit = false,
}) {
  if (fit) {
    // one line, shrunk (never ellipsised) until it fits maxWidth
    final probe = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    if (probe.width > maxWidth && maxWidth > 0) {
      final k = maxWidth / probe.width;
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(k);
      probe.paint(
        canvas,
        Offset(
          -(anchor.x + 1) / 2 * probe.width,
          -(anchor.y + 1) / 2 * probe.height,
        ),
      );
      canvas.restore();
      return Size(maxWidth, probe.height * k);
    }
  }
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: align,
    textScaler: scaler,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  tp.paint(
    canvas,
    Offset(
      at.dx - (anchor.x + 1) / 2 * tp.width,
      at.dy - (anchor.y + 1) / 2 * tp.height,
    ),
  );
  return tp.size;
}

/// Diagonal lines inside [clip]: the "pattern" that tells two shapes apart without colour.
void hatch(
  Canvas canvas,
  Path clip,
  Rect bounds,
  Color color, {
  double gap = 6,
}) {
  canvas.save();
  canvas.clipPath(clip);
  final p = Paint()
    ..color = color
    ..strokeWidth = 1.6;
  for (var x = bounds.left - bounds.height; x < bounds.right; x += gap) {
    canvas.drawLine(
      Offset(x, bounds.bottom),
      Offset(x + bounds.height, bounds.top),
      p,
    );
  }
  canvas.restore();
}

/// How strongly the i-th series is filled: 1.0, 0.62, 0.38, 0.2 (and every other one hatched).
double shadeFor(int i) => const [1.0, 0.62, 0.38, 0.2][i % 4];

/// A filled rounded bar of [fraction] of the width: solid, or outlined and hatched.
class HBarPainter extends CustomPainter {
  HBarPainter({required this.fraction, required this.color, this.solid = true});
  final double fraction;
  final Color color;
  final bool solid;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
    final w = size.width * fraction.clamp(0.0, 1.0);
    if (w < 1) return;
    final rect = Rect.fromLTWH(0, 0, math.max(w, size.height), size.height);
    final rr = RRect.fromRectAndRadius(rect, r);
    if (solid) {
      canvas.drawRRect(rr, Paint()..color = color);
    } else {
      canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: 0.18));
      hatch(canvas, Path()..addRRect(rr), rect, color.withValues(alpha: 0.55));
      canvas.drawRRect(
        rr.deflate(1),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(HBarPainter o) =>
      o.fraction != fraction || o.color != color || o.solid != solid;
}

Widget hbar(
  double fraction,
  Color color, {
  bool solid = true,
  double height = 14,
}) => SizedBox(
  height: height,
  width: double.infinity,
  child: CustomPaint(
    painter: HBarPainter(fraction: fraction, color: color, solid: solid),
  ),
);

TextStyle labelStyle([double size = 14, double alpha = 0.85]) =>
    body(size, color: Colors.white.withValues(alpha: alpha));

TextStyle valueStyle([double size = 16]) => body(size, weight: FontWeight.w800);
