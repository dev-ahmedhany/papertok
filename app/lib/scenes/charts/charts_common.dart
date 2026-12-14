import 'dart:math' as math;

import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../fit_text.dart';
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

/// A signed number ("-3", "−3%", "+5") keeps its sign on its left inside right-to-left (Arabic) text:
/// it is wrapped in a left-to-right isolate (invisible, zero width). Other text is returned as is.
String keepLtr(String s) =>
    RegExp(r'^[-+−±]').hasMatch(s) ? '\u2066$s\u2069' : s;

/// 98.5 -> "98.5", 12.0 -> "12", 1234567 -> "1,234,567" (keeps the precision the paper gave).
/// Negative numbers come wrapped by [keepLtr]; [fmtRaw] is the bare text.
String fmt(Object? v) => keepLtr(fmtRaw(v));

String fmtRaw(Object? v) {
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

String valueText(Object? v, String unit) =>
    unit == '%' ? keepLtr('${fmtRaw(v)}%') : withUnit(fmt(v), unit);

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

/// 'up' / 'down' / anything else (unchanged) as a word in the UI language.
String directionWord(AppLocalizations l, String dir) => l.chartDirection(dir);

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
    this.dense = false,
  });
  final Scene scene;
  final Color accent;
  final String summary;
  final Widget child;
  final String? title;
  final double maxWidth;

  /// A long list of rows: the title keeps one line and the caption two, to leave the room to the rows
  /// (the scene would otherwise be scaled down until its text is too small to read).
  final bool dense;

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
                          FitText(
                            head,
                            style: display(26),
                            maxLines: dense ? 1 : 2,
                          ),
                          const SizedBox(height: 14),
                        ],
                        child,
                        if (caption.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          FitText(
                            caption,
                            maxLines: dense ? 2 : 3,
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

/// Text prepared for a canvas by the one text rule (same order as [FitText]):
///  1. a word is never broken in the middle;
///  2. the font shrinks (never below [minPx] on screen) until the longest word fits [maxWidth]
///     (a one-line text shrinks until the whole line fits);
///  3. then it wraps at word boundaries, up to [maxLines];
///  4. what still does not fit is cut with "…".
/// Units are glued ("9 min", "km/s") so they stay together.
/// The chart itself is always drawn left to right (numbers and axes as written); the text of a label
/// takes the direction of its own words (an Arabic label is right-to-left) unless [direction] is given.
class FitLabel {
  FitLabel(
    String text,
    TextStyle style,
    double maxWidth,
    TextScaler scaler, {
    TextAlign align = TextAlign.left,
    int maxLines = 1,
    double minPx = 12,
    TextDirection? direction,
  }) {
    final shown = glueUnits(text);
    TextPainter make(double width, int lines) => TextPainter(
      text: TextSpan(text: shown, style: style),
      textDirection: direction ?? textDirectionOf(shown),
      textAlign: align,
      textScaler: scaler,
      maxLines: lines,
      ellipsis: '…',
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout(maxWidth: width);
    double widthOf(String s) => textWidth(s, style, scaler);
    final longest = shown
        .split(RegExp(r'[ \t\n]+'))
        .fold<double>(0, (m, w) => math.max(m, widthOf(w)));
    final px = scaler.scale(style.fontSize ?? 14);
    final minK = px <= 0 ? 1.0 : math.min(1.0, minPx / px);
    final need = maxLines == 1 ? widthOf(shown) : longest;
    k = maxWidth > 0 && need > maxWidth ? math.max(maxWidth / need, minK) : 1.0;
    // a word that still does not fit is cut with "…" on one line, never split
    final lines = longest * k > maxWidth + 0.5 ? 1 : maxLines;
    tp = make(maxWidth > 0 ? maxWidth / k : 1e6, lines);
  }

  late final TextPainter tp;

  /// Scale applied when the font had to shrink (1.0 = as styled).
  late final double k;

  Size get size => Size(tp.width * k, tp.height * k);

  void paint(Canvas canvas, Offset topLeft) {
    canvas.save();
    canvas.translate(topLeft.dx, topLeft.dy);
    if (k != 1) canvas.scale(k);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }
}

/// Draws [text] so that its [anchor] point sits at [at] (Alignment.center = centred on the point),
/// by the rule of [FitLabel]. [fit] is kept for old callers: the rule always applies.
Size drawText(
  Canvas canvas,
  String text,
  Offset at,
  TextStyle style, {
  Alignment anchor = Alignment.topLeft,
  double maxWidth = 160,
  TextAlign align = TextAlign.left,
  TextScaler scaler = TextScaler.noScaling,
  bool fit = true,
  int maxLines = 1,
  double minPx = 12,
  TextDirection? direction,
}) {
  final l = FitLabel(
    text,
    style,
    maxWidth,
    scaler,
    align: align,
    maxLines: maxLines,
    minPx: minPx,
    direction: direction,
  );
  final s = l.size;
  l.paint(
    canvas,
    Offset(
      at.dx - (anchor.x + 1) / 2 * s.width,
      at.dy - (anchor.y + 1) / 2 * s.height,
    ),
  );
  return s;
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
double shadeFor(int i) => const [1.0, 0.7, 0.5, 0.34][i % 4];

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

// ---- shared helpers for the painters ----------------------------------------------------------

double textWidth(String text, TextStyle style, TextScaler scaler) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  return tp.width;
}

/// Height of one line of [style] at the user's text scale, for reserving rows in a painter.
double lineHeight(TextStyle style, TextScaler scaler) =>
    scaler.scale(style.fontSize ?? 14) * 1.3;

/// Show every step-th label so that labels `widest` px wide never touch: the last one always shows.
int thinStep(double widest, double slot, {double gap = 6}) =>
    slot <= 0 ? 1 : math.max(1, ((widest + gap) / slot).ceil());

bool showLabel(int i, int n, int step) => step <= 1 || (n - 1 - i) % step == 0;

/// 1234 -> "1.2k", 100000 -> "100k", 2500000 -> "2.5M". Only for tight spots; the full number stays in
/// the screen-reader label.
String abbr(Object? v) {
  if (v is! num) return '$v';
  final a = v.abs();
  String one(double x, String suffix) {
    final t = x.toStringAsFixed(1);
    return '${t.endsWith('.0') ? t.substring(0, t.length - 2) : t}$suffix';
  }

  final sign = v < 0 ? '-' : '';
  if (a >= 1e9) return keepLtr('$sign${one(a / 1e9, 'B')}');
  if (a >= 1e6) return keepLtr('$sign${one(a / 1e6, 'M')}');
  if (a >= 1e3) return keepLtr('$sign${one(a / 1e3, 'k')}');
  return fmt(v);
}

/// Right-to-left when most of [text]'s words are (Arabic), else left-to-right.
TextDirection textDirectionOf(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;

double _luminance(Color c) => c.computeLuminance();

double contrast(Color a, Color b) {
  final l1 = _luminance(a), l2 = _luminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

const _bg = Color(0xFF0A0A0F);

/// [c] lightened until it reads (>= 4.5:1) on the dark background: for small coloured text.
Color readable(Color c) {
  var out = c;
  for (var i = 0; i < 10 && contrast(out, _bg) < 4.5; i++) {
    out = Color.lerp(out, Colors.white, 0.15)!;
  }
  return out;
}

/// Black or white, whichever reads better on [bg] (opaque).
Color inkOn(Color bg) =>
    contrast(Colors.black, bg) >= contrast(Colors.white, bg)
    ? Colors.black
    : Colors.white;

/// Same as [hatch] with lines the other way: together they make a cross-hatch.
void hatchBack(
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
  for (var x = bounds.left; x < bounds.right + bounds.height; x += gap) {
    canvas.drawLine(
      Offset(x, bounds.bottom),
      Offset(x - bounds.height, bounds.top),
      p,
    );
  }
  canvas.restore();
}

/// The texture of the i-th series: odd ones hatched, from the 5th on also cross-hatched, so that
/// no two of the first eight look alike.
void paintTexture(
  Canvas canvas,
  Path path,
  Rect rect,
  int i, {
  double gap = 5,
}) {
  if (i.isOdd) {
    hatch(canvas, path, rect, Colors.black.withValues(alpha: 0.45), gap: gap);
  }
  if (i >= 4) {
    hatchBack(
      canvas,
      path,
      rect,
      Colors.black.withValues(alpha: 0.45),
      gap: gap + 2,
    );
  }
}

/// A value kept on one line, aligned to the row's end, at most [maxWidth] wide: a wider value shrinks
/// to the 12 px floor, then is cut with "…" (never wrapped, never split).
Widget valueCell(String text, TextStyle style, double maxWidth) =>
    ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: FitText(text, style: style, maxLines: 1, textAlign: TextAlign.end),
    );

/// [style] at the largest size (not below 12) at which the longest word of [texts] fits [width]; for
/// places where [FitText] cannot go (inside an IntrinsicHeight).
TextStyle fitStyle(
  BuildContext context,
  List<String> texts,
  TextStyle style,
  double width,
) => style.copyWith(
  fontSize: fitFontSize(context, texts, style, width, 12) ?? 12,
);
