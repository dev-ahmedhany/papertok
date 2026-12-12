import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';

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
  'muted' => Colors.white.withValues(alpha: 0.45),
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

// ---- drawing helpers ---------------------------------------------------------------------------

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
  bool mono = false,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style:
          (mono
                  ? body(size, color: color, weight: weight)
                  : body(size, color: color, weight: weight))
              .copyWith(height: 1.15),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  final dx = switch (align) {
    TextAlign.left || TextAlign.start => at.dx,
    TextAlign.right || TextAlign.end => at.dx - tp.width,
    _ => at.dx - tp.width / 2,
  };
  tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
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
                      Text(
                        caption,
                        textAlign: TextAlign.center,
                        style: body(
                          19,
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
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (_, _) => CustomPaint(
          painter: widget.painter(
            Curves.easeOutCubic.transform(_intro.value),
            _loop.value,
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );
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
