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
            12,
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
                  Text(
                    myth,
                    style: body(19, color: Colors.white60).copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: Colors.white60,
                      decorationThickness: 2,
                    ),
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
                  Text(fact, style: display(22, height: 1.25)),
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
                  12,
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
                      Expanded(child: Text(t, style: body(17))),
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
          enter(context, Text(scene.str('title'), style: display(28)), 0),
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
                  Text(cause, style: display(22, height: 1.2)),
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
                      child: Text(via, style: body(15, color: Colors.white70)),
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
                  Text(effect, style: display(22, height: 1.2)),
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
    Widget cell(String key, int i) {
      final on = hi == key;
      return Expanded(
        child: enter(
          context,
          Container(
            height: 96,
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
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(scene.str(key), style: body(15, height: 1.25)),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '↑ ${scene.str('y_label')}',
            style: body(14, color: Colors.white70, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              cell('top_left', 0),
              const SizedBox(width: 8),
              cell('top_right', 1),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              cell('bottom_left', 2),
              const SizedBox(width: 8),
              cell('bottom_right', 3),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${scene.str('x_label')} →',
              style: body(14, color: Colors.white70, weight: FontWeight.w700),
            ),
          ),
        ],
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
      align: Alignment.center,
      child: enter(
        context,
        LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final d = w * 0.7; // circle diameter
            const h = 250.0;
            final top = (h - d) / 2 + 10;
            final lens = d * 2 - w; // width of the overlap
            return SizedBox(
              width: w,
              height: h + 40,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _VennPainter(accent, d, top + 30),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    width: w / 2 - 4,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l, style: display(17)),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    width: w / 2 - 4,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(r, style: display(17)),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: top + 30 - top,
                    width: d - lens,
                    height: d,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Center(
                        child: Text(
                          scene.str('left_only'),
                          textAlign: TextAlign.center,
                          style: body(14, height: 1.25),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: d - lens,
                    top: 30,
                    width: lens,
                    height: d,
                    child: Center(
                      child: Text(
                        scene.str('shared'),
                        textAlign: TextAlign.center,
                        style: display(14, height: 1.2),
                      ),
                    ),
                  ),
                  Positioned(
                    left: d,
                    top: 30,
                    width: d - lens,
                    height: d,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Center(
                        child: Text(
                          scene.str('right_only'),
                          textAlign: TextAlign.center,
                          style: body(14, height: 1.25),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
          enter(context, Text(scene.str('title'), style: display(28)), 0),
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
                        child: Text(field(items[i], 'text'), style: body(17)),
                      ),
                      Text(
                        done(items[i]) ? 'done' : 'to do',
                        style: body(
                          12,
                          color: Colors.white60,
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
