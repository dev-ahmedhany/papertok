import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../fit_text.dart';
import '../scene_common.dart';

export '../fit_text.dart';

/// Shared pieces of the science scene family: colour roles that never rely on hue alone,
/// text drawing for painters, a frame (glow + caption + Semantics) and an animated canvas.

// ---- data helpers ------------------------------------------------------------------------------

/// A list of objects from the scene JSON ([] when missing).
List<Map<String, dynamic>> objs(Scene s, String key) => s.data[key] is List
    ? [
        for (final e in s.data[key] as List)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

/// A list of strings from the scene JSON ([] when missing).
List<String> strs(Scene s, String key) => s.data[key] is List
    ? [for (final e in s.data[key] as List) '$e']
    : const [];

double? numOf(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');

/// 3 -> "3", 0.8 -> "0.8", 1234.5 -> "1234.5" (what the abstract wrote, without a trailing ".0").
String fmtNum(dynamic v) {
  final d = numOf(v);
  if (d == null) return '';
  if (d == d.roundToDouble() && d.abs() < 1e15) return d.toInt().toString();
  return d.toString();
}

// ---- colour roles: a role is a colour AND a shape, so meaning never depends on hue alone ----------

Color roleColor(String role, Color accent) => switch (role) {
  'positive' => accentColors['lime']!,
  'negative' => accentColors['rose']!,
  'neutral' => Colors.white.withValues(alpha: 0.85),
  'muted' => Colors.white.withValues(alpha: 0.6),
  _ => accent,
};

/// Text mark that goes with a role: ▲ positive, ▼ negative, ◆ neutral, ■ muted, ● accent.
String roleMark(String role) => switch (role) {
  'positive' => '▲',
  'negative' => '▼',
  'neutral' => '◆',
  'muted' => '■',
  _ => '●',
};

/// Draws the role's shape (circle, triangle up/down, diamond, square) centred on [c].
void drawMark(Canvas canvas, Offset c, double r, String role, Paint paint) {
  switch (role) {
    case 'positive':
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy + r * 0.8)
          ..lineTo(c.dx - r, c.dy + r * 0.8)
          ..close(),
        paint,
      );
    case 'negative':
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy + r)
          ..lineTo(c.dx + r, c.dy - r * 0.8)
          ..lineTo(c.dx - r, c.dy - r * 0.8)
          ..close(),
        paint,
      );
    case 'neutral':
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r * 1.1)
          ..lineTo(c.dx + r * 1.1, c.dy)
          ..lineTo(c.dx, c.dy + r * 1.1)
          ..lineTo(c.dx - r * 1.1, c.dy)
          ..close(),
        paint,
      );
    case 'muted':
      canvas.drawRect(
        Rect.fromCenter(center: c, width: r * 1.8, height: r * 1.8),
        paint,
      );
    default:
      canvas.drawCircle(c, r, paint);
  }
}

/// 1234567 -> "1,234,567" (integer part of numbers with 5+ digits; shorter ones are left alone).
String groupDigits(String n) {
  final m = RegExp(r'^(-?)(\d{5,})(\..*)?$').firstMatch(n);
  if (m == null) return n;
  final d = m.group(2)!;
  final out = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && (d.length - i) % 3 == 0) out.write(',');
    out.write(d[i]);
  }
  return '${m.group(1)}$out${m.group(3) ?? ''}';
}

/// Width of a single line of [text] as [paintText] would draw it.
double textWidth(
  String text,
  double size, {
  FontWeight weight = FontWeight.w600,
}) => (TextPainter(
  text: TextSpan(
    text: text,
    style: body(size, weight: weight),
  ),
  textDirection: TextDirection.ltr,
)..layout()).width;

// ---- drawing helpers ---------------------------------------------------------------------------

/// A painted label is laid out in its own reading direction (an Arabic name right-to-left), while
/// the picture itself (axes, maps, circuits, numbers) stays left-to-right.
TextDirection labelDirection(String text) =>
    intl.Bidi.detectRtlDirectionality(text)
    ? TextDirection.rtl
    : TextDirection.ltr;

/// Paints [text] centred on [at] (or anchored by [align]). Returns the painted size.
Size paintText(
  Canvas canvas,
  String text,
  Offset at, {
  double size = 13,
  Color color = Colors.white,
  double maxWidth = 140,
  TextAlign align = TextAlign.center,
  FontWeight weight = FontWeight.w600,
  int maxLines = 2,
  double minSize = 12, // text never gets smaller than this
  bool mono = false,
  Rect? within, // keep the whole text inside this rectangle (shifts it, never cuts it)
  Offset? away, // unit direction: [at] is a marker centre and the text sits outside [gap] px of it
  double gap = 0,
  List<Rect>? avoid, // rectangles already taken (markers, other labels); the label moves off them
  bool chip = false, // dark rounded plate behind the text so lines/shapes never strike through it
}) {
  // The scene text rule (same order as FitText): glue units, shrink to the 12 px floor until the
  // longest word fits, wrap at word boundaries, then ellipsize. A word is never split.
  final shown = glueUnits(text);
  final dir = labelDirection(shown);
  final words = shown.split(RegExp(r'[ \t\n]+'));
  var longest = '';
  for (final w in words) {
    if (w.length > longest.length) longest = w;
  }
  TextStyle styleAt(double s) =>
      body(s, color: color, weight: weight).copyWith(height: 1.15);
  var fs = math.max(size, minSize);
  while (fs > minSize &&
      (TextPainter(
            text: TextSpan(text: longest, style: styleAt(fs)),
            textDirection: TextDirection.ltr,
          )..layout()).width >
          maxWidth) {
    fs = math.max(minSize, fs - 0.5);
  }
  final wordFits =
      (TextPainter(
        text: TextSpan(text: longest, style: styleAt(fs)),
        textDirection: TextDirection.ltr,
      )..layout()).width <=
      maxWidth;
  final tp = TextPainter(
    text: TextSpan(text: shown, style: styleAt(fs)),
    textAlign: align,
    textDirection: dir,
    maxLines: wordFits ? maxLines : 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  // Top-left corner of the text when it sits on [dir] side of the marker [at].
  Offset place(Offset base, Offset? dir, [double extra = 0]) {
    var p = base;
    if (dir != null) {
      p =
          base +
          dir * (gap + extra) +
          Offset(dir.dx * tp.width / 2, dir.dy * tp.height / 2);
    }
    final dx = switch (align) {
      TextAlign.left || TextAlign.start => p.dx,
      TextAlign.right || TextAlign.end => p.dx - tp.width,
      _ => p.dx - tp.width / 2,
    };
    var x = dx, y = p.dy - tp.height / 2;
    if (within != null) {
      x = x.clamp(within.left, math.max(within.left, within.right - tp.width));
      y = y.clamp(within.top, math.max(within.top, within.bottom - tp.height));
    }
    return Offset(x, y);
  }

  Rect boxAt(Offset o) =>
      Rect.fromLTWH(o.dx - 3, o.dy - 1, tp.width + 6, tp.height + 2);
  var corner = place(at, away);
  if (avoid != null && away != null) {
    // collision avoidance: try the other sides of the marker, keep the first free one
    final tries = <Offset>[
      away,
      Offset(-away.dx, -away.dy),
      Offset(0, away.dy <= 0 ? -1 : 1),
      Offset(0, away.dy <= 0 ? 1 : -1),
      const Offset(1, 0),
      const Offset(-1, 0),
      Offset(-away.dy, away.dx),
      Offset(away.dy, -away.dx),
      const Offset(0.7071, 0.7071),
      const Offset(-0.7071, 0.7071),
      const Offset(0.7071, -0.7071),
      const Offset(-0.7071, -0.7071),
    ];
    var best = corner;
    var bestHits = 1 << 30;
    for (final extra in [0.0, 12.0, 26.0]) {
      for (final d in tries) {
        final o = place(at, d, extra);
        final hits = avoid.where((r) => r.overlaps(boxAt(o))).length;
        if (hits < bestHits) {
          best = o;
          bestHits = hits;
        }
        if (hits == 0) break;
      }
      if (bestHits == 0) break;
    }
    corner = best;
  }
  final x = corner.dx, y = corner.dy;
  avoid?.add(boxAt(corner));
  if (chip) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3, y - 1, tp.width + 6, tp.height + 2),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF0A0A0F).withValues(alpha: 0.82),
    );
  }
  tp.paint(canvas, Offset(x, y));
  return tp.size;
}

/// Linear map of [t] from [a]..[b] (clamped) to 0..1: lets one intro progress drive staggered parts.
double part(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Dashed line from [a] to [b].
void dashedLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint, {
  double dash = 6,
  double gap = 5,
}) {
  final len = (b - a).distance;
  if (len == 0) return;
  final dir = (b - a) / len;
  for (double d = 0; d < len; d += dash + gap) {
    canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, len), paint);
  }
}

// ---- widgets -----------------------------------------------------------------------------------

/// Glow + centred content + caption under it. The Semantics label is the caption plus a short
/// data summary, so a screen reader hears the numbers the picture shows.
class ScienceFrame extends StatelessWidget {
  const ScienceFrame({
    super.key,
    required this.scene,
    required this.accent,
    required this.summary,
    required this.child,
  });
  final Scene scene;
  final Color accent;
  final String summary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final caption = scene.str('caption');
    return liveRegion(
      summary.isEmpty ? caption : '$caption. $summary',
      Stack(
        children: [
          Glow(color: accent, size: 520, alignment: const Alignment(0, -0.2)),
          SceneBody(
            align: Alignment.center,
            // The whole scene is scaled to fit the screen, so a huge text scale would only shrink the
            // picture; the caption (also spoken and read by screen readers) grows up to 1.4x.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.4,
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: child,
                      ),
                    ),
                    const SizedBox(height: 18),
                    animateIn(
                      context,
                      FitText(
                        caption.replaceAll(RegExp(r' (?=[Ωµ°])'), '\u00A0'),
                        maxLines: 6,
                        textAlign: TextAlign.center,
                        style: body(
                          17,
                          color: Colors.white.withValues(alpha: 0.88),
                          weight: FontWeight.w500,
                        ),
                      ),
                      [FadeEffect(duration: 500.ms)],
                      delay: 500.ms,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef PainterBuilder = CustomPainter Function(double t, double loop);

/// A [ScienceFrame] whose picture is a CustomPainter driven by an intro progress `t` (0..1) and,
/// for [loop] scenes, a repeating `loop` (0..1). Reduced motion: final frame at once, no loop.
class ScienceCanvas extends StatefulWidget {
  const ScienceCanvas({
    super.key,
    required this.scene,
    required this.accent,
    required this.summary,
    required this.painter,
    this.aspect = 1.1,
    this.loop = false,
  });
  final Scene scene;
  final Color accent;
  final String summary;
  final PainterBuilder painter;
  final double aspect;
  final bool loop;

  @override
  State<ScienceCanvas> createState() => _ScienceCanvasState();
}

class _ScienceCanvasState extends State<ScienceCanvas>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _loop;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final ms = (widget.scene.ms * 0.45).clamp(900, 2200).toInt();
    _intro = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _intro.value = 1;
      _loop.value = 0.35; // a pleasant still frame
    } else {
      _intro.forward();
      if (widget.loop) _loop.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScienceFrame(
    scene: widget.scene,
    accent: widget.accent,
    summary: widget.summary,
    child: AspectRatio(
      aspectRatio: widget.aspect,
      child: LayoutBuilder(
        builder: (context, box) {
          // At big text scales SceneBody widens the layout and scales everything down, which would
          // shrink the painted text with it. Paint in the (smaller) on-screen size and scale up
          // again, so the picture looks the same at every text scale.
          final screenW = MediaQuery.sizeOf(context).width;
          final avail = screenW - (screenW < 330 ? 28 : 56);
          final k = box.maxWidth > avail && avail > 0
              ? (avail / box.maxWidth).clamp(0.3, 1.0)
              : 1.0;
          return AnimatedBuilder(
            animation: Listenable.merge([_intro, _loop]),
            builder: (_, _) => CustomPaint(
              painter: _ScaledPainter(
                widget.painter(
                  Curves.easeOutCubic.transform(_intro.value),
                  _loop.value,
                ),
                k,
              ),
              size: Size.infinite,
            ),
          );
        },
      ),
    ),
  );
}

/// Runs [inner] in a canvas [k] times smaller than the real one, scaled back up when drawing.
class _ScaledPainter extends CustomPainter {
  _ScaledPainter(this.inner, this.k);
  final CustomPainter inner;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    if (k >= 1) return inner.paint(canvas, size);
    canvas.save();
    canvas.scale(1 / k);
    inner.paint(canvas, size * k);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScaledPainter old) =>
      old.k != k || inner.shouldRepaint(old.inner);
}

/// Base painter: repaints when the animation values or the accent change.
abstract class SciencePainter extends CustomPainter {
  SciencePainter(this.t, this.loop, this.accent);
  final double t;
  final double loop;
  final Color accent;

  @override
  bool shouldRepaint(covariant SciencePainter old) =>
      old.t != t || old.loop != loop || old.accent != accent;
}
