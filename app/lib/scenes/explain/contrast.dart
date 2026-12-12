import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../scene_common.dart';
import 'explain_common.dart';

/// A small tag with an icon AND a word, so the meaning never rests on colour.
Widget _tag(IconData icon, String text, Color accent, {bool strong = false}) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: strong ? accent : Colors.white70),
        const SizedBox(width: 6),
        Text(
          text.toUpperCase(),
          style: body(
            13,
            color: strong ? Colors.white : Colors.white70,
            weight: FontWeight.w700,
          ).copyWith(letterSpacing: 1.1),
        ),
      ],
    );

/// A myth (crossed out) above the fact.
class MythFactScene extends SceneBase {
  const MythFactScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final myth = scene.str('myth');
    final fact = scene.str('fact');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Myth or fact',
      summary: 'Myth: $myth. Fact: $fact',
      child: Column(
        children: [
          enter(
            context,
            panel(
              accent: accent,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tag(Icons.close_rounded, 'Myth', accent),
                  const SizedBox(height: 8),
                  fit(
                    myth,
                    body(19, color: Colors.white70).copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: Colors.white70,
                      decorationThickness: 2,
                    ),
                    8,
                  ),
                ],
              ),
            ),
            0,
          ),
          const SizedBox(height: 12),
          enter(
            context,
            panel(
              accent: accent,
              strong: true,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tag(Icons.check_rounded, 'Fact', accent, strong: true),
                  const SizedBox(height: 8),
                  fit(fact, display(22, height: 1.25), 10),
                ],
              ),
            ),
            2,
          ),
        ],
      ),
    );
  }
}

/// Strengths marked "+", limits marked "−" (signs and words, not just colours).
class ProsConsScene extends SceneBase {
  const ProsConsScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final pros = strings(scene, 'pros');
    final cons = strings(scene, 'cons');
    Widget group(String name, String sign, List<String> items, int start) =>
        panel(
          accent: accent,
          strong: sign == '+',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.toUpperCase(),
                style: body(
                  13,
                  color: Colors.white70,
                  weight: FontWeight.w700,
                ).copyWith(letterSpacing: 1.1),
              ),
              const SizedBox(height: 8),
              for (final t in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      badge(sign, accent, size: 26, filled: sign == '+'),
                      const SizedBox(width: 10),
                      Expanded(child: fit(t, body(17), 3)),
                    ],
                  ),
                ),
            ],
          ),
        );
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Pros and cons',
      summary:
          '${scene.str('title')}. Pros: ${pros.join(', ')}. Cons: ${cons.join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(28), 2), 0),
          const SizedBox(height: 12),
          enter(context, group('Pros', '+', pros, 0), 1),
          const SizedBox(height: 10),
          enter(context, group('Cons', '−', cons, 1), 2),
        ],
      ),
    );
  }
}

/// A cause, an arrow (with an optional label on it) and its effect.
class CauseEffectScene extends SceneBase {
  const CauseEffectScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cause = scene.str('cause');
    final effect = scene.str('effect');
    final via = scene.str('via');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Cause and effect',
      summary: 'Cause: $cause. ${via.isEmpty ? '' : '$via. '}Effect: $effect',
      child: Column(
        children: [
          enter(
            context,
            panel(
              accent: accent,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tag(Icons.flag_outlined, 'Cause', accent),
                  const SizedBox(height: 6),
                  fit(cause, display(22, height: 1.2), 8),
                ],
              ),
            ),
            0,
          ),
          enter(
            context,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.arrow_downward_rounded, color: accent, size: 34),
                  if (via.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: fit(via, body(16, color: Colors.white70), 4),
                    ),
                  ],
                ],
              ),
            ),
            1,
          ),
          enter(
            context,
            panel(
              accent: accent,
              strong: true,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tag(Icons.bolt_rounded, 'Effect', accent, strong: true),
                  const SizedBox(height: 6),
                  fit(effect, display(22, height: 1.2), 8),
                ],
              ),
            ),
            2,
          ),
        ],
      ),
    );
  }
}

/// Four quadrants between two axes. The highlighted one has a thick border AND a star.
class Matrix2x2Scene extends SceneBase {
  const Matrix2x2Scene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final hi = scene.str('highlight');
    const keys = ['top_left', 'top_right', 'bottom_left', 'bottom_right'];
    Widget cell(String key, int i, double size, bool fits) {
      final on = hi == key;
      return Expanded(
        child: enter(
          context,
          Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: inkSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: on ? accent : Colors.white12,
                width: on ? 3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (on) Icon(Icons.star_rounded, color: accent, size: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    scene.str(key),
                    style: body(size, height: 1.25),
                    maxLines: fits ? 4 : 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          i,
        ),
      );
    }

    final cells = [
      'top_left',
      'top_right',
      'bottom_left',
      'bottom_right',
    ].map((k) => scene.str(k)).join(', ');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Two by two',
      summary:
          'Up: ${scene.str('y_label')}. Right: ${scene.str('x_label')}. '
          'Top left, top right, bottom left, bottom right: $cells.'
          '${hi.isEmpty ? '' : ' Highlighted: ${scene.str(hi)}.'}',
      child: LayoutBuilder(
        builder: (context, c) {
          // one font size for all four cells: the longest word must fit a cell
          final fitted = fitFontSize(
            context,
            [for (final k in keys) scene.str(k)],
            body(15),
            (c.maxWidth - 8) / 2 - 32,
            12,
          );
          final fits = fitted != null;
          // A word too wide for a half-width cell at 12 px: one cell per row (full width).
          final stacked = !fits;
          final size = fitted ?? 12;
          Widget pair(String a, int ia, String b, int ib) => stacked
              ? Column(
                  children: [
                    Row(children: [cell(a, ia, size, true)]),
                    const SizedBox(height: 8),
                    Row(children: [cell(b, ib, size, true)]),
                  ],
                )
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cell(a, ia, size, true),
                      const SizedBox(width: 8),
                      cell(b, ib, size, true),
                    ],
                  ),
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(
                '↑ ${scene.str('y_label')}',
                style: body(14, color: Colors.white70, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              pair('top_left', 0, 'top_right', 1),
              const SizedBox(height: 8),
              pair('bottom_left', 2, 'bottom_right', 3),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FitText(
                  '${scene.str('x_label')} →',
                  style: body(
                    14,
                    color: Colors.white70,
                    weight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Two overlapping circles; the left one is drawn solid, the right one dashed, and every
/// region carries its own text.
class VennScene extends SceneBase {
  const VennScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = scene.str('left_label');
    final r = scene.str('right_label');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Overlap',
      summary:
          '$l only: ${scene.str('left_only')}. Both: ${scene.str('shared')}. '
          '$r only: ${scene.str('right_only')}',
      child: enter(
        context,
        LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final d = w * 0.62; // circle diameter
            final h = d + 8;
            final lens = d * 2 - w; // width of the overlap
            // A numbered badge sits in each region; the legend below says what each number is.
            Widget mark(String n, double cx) => Positioned(
              left: cx - 15,
              top: h / 2 - 15,
              child: badge(n, accent, size: 30),
            );
            Widget legend(String n, String name, String text) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  badge(n, accent, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: fit('$name: $text', body(16, height: 1.25), 3),
                  ),
                ],
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fit(l, display(17), 2)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: fit(r, display(17), 2, align: TextAlign.right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _VennPainter(accent, d, 4)),
                      ),
                      mark('1', (d - lens) / 2),
                      mark('2', w / 2),
                      mark('3', w - (d - lens) / 2),
                    ],
                  ),
                ),
                legend('1', '$l only', scene.str('left_only')),
                legend('2', 'Both', scene.str('shared')),
                legend('3', '$r only', scene.str('right_only')),
              ],
            );
          },
        ),
        0,
      ),
    );
  }
}

class _VennPainter extends CustomPainter {
  _VennPainter(this.accent, this.d, this.top);
  final Color accent;
  final double d;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final r = d / 2;
    final left = Offset(r, top + r);
    final right = Offset(size.width - r, top + r);
    for (final c in [left, right]) {
      canvas.drawCircle(c, r, Paint()..color = accent.withValues(alpha: 0.16));
    }
    final solid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white;
    canvas.drawCircle(left, r, solid);
    // dashed right circle (a second cue besides the text)
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = accent;
    const n = 28;
    for (var i = 0; i < n; i += 2) {
      canvas.drawArc(
        Rect.fromCircle(center: right, radius: r),
        i * 6.2832 / n,
        6.2832 / n,
        false,
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(_VennPainter old) =>
      old.accent != accent || old.d != d || old.top != top;
}

/// A to-do list: ☑ + the word "done" or ☐ + "to do".
class ChecklistScene extends SceneBase {
  const ChecklistScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final items = objects(scene, 'items');
    bool done(Map<String, dynamic> m) => m['done'] == true;
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Checklist',
      summary: [
        for (final m in items)
          '${field(m, 'text')}: ${done(m) ? 'done' : 'not done'}',
      ].join('. '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(28), 2), 0),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: enter(
                context,
                panel(
                  accent: accent,
                  strong: done(items[i]),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  Row(
                    children: [
                      Icon(
                        done(items[i])
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: done(items[i]) ? accent : Colors.white54,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: fit(field(items[i], 'text'), body(17), 3),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        done(items[i]) ? 'done' : 'to do',
                        style: body(
                          13,
                          color: Colors.white70,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                i + 1,
              ),
            ),
        ],
      ),
    );
  }
}
