import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'explain_common.dart';

/// A rounded "pill" node (start / stage).
Widget _pill(
  String text,
  Color accent, {
  bool strong = false,
  double size = 17,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  decoration: BoxDecoration(
    color: inkSoft,
    borderRadius: BorderRadius.circular(40),
    border: Border.all(
      color: strong ? accent : Colors.white24,
      width: strong ? 2.5 : 1,
    ),
  ),
  child: fit(text, body(size, weight: FontWeight.w600), 2),
);

Widget _arrowDown(Color accent) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Icon(Icons.arrow_downward_rounded, color: accent, size: 26),
);

/// Start, a yes/no decision and the two outcomes. Shapes differ (pill, diamond icon, square
/// panels) and the outcomes are tagged with the words "Yes" and "No" plus ✓ / ✗.
class FlowchartScene extends SceneBase {
  const FlowchartScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget outcome(String word, IconData icon, String text, bool yes, int i) =>
        Expanded(
          child: enter(
            context,
            panel(
              accent: accent,
              strong: yes,
              padding: const EdgeInsets.all(12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: yes ? accent : Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          word.toUpperCase(),
                          style: body(
                            13,
                            weight: FontWeight.w700,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  fit(text, body(15, height: 1.25), 5),
                ],
              ),
            ),
            i,
          ),
        );
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: l.explainKickerFlowchart,
      summary: l.explainFlowchartSummary(
        scene.str('title'),
        scene.str('start'),
        scene.str('question'),
        scene.str('yes'),
        scene.str('no'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(26), 2), 0),
          const SizedBox(height: 10),
          Center(child: enter(context, _pill(scene.str('start'), accent), 1)),
          Center(child: _arrowDown(accent)),
          enter(
            context,
            panel(
              accent: accent,
              strong: true,
              Row(
                children: [
                  Icon(Icons.diamond_outlined, color: accent, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: fit(
                      scene.str('question'),
                      display(19, height: 1.2),
                      4,
                    ),
                  ),
                ],
              ),
            ),
            2,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              outcome(
                l.explainYes,
                Icons.check_rounded,
                scene.str('yes'),
                true,
                3,
              ),
              const SizedBox(width: 10),
              outcome(
                l.explainNo,
                Icons.close_rounded,
                scene.str('no'),
                false,
                4,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Numbered stages joined by arrows, wrapping onto a second row when needed.
class PipelineScene extends SceneBase {
  const PipelineScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final stages = strings(scene, 'stages');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: l.explainKickerPipeline,
      summary:
          '${scene.str('title')}: ${[for (var i = 0; i < stages.length; i++) l.explainStage(i + 1, stages[i])].join('; ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(28), 2), 0),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < stages.length; i++)
                // The arrow belongs to the chip after it, so a wrapped line never starts or ends
                // with a dangling arrow.
                enter(
                  context,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: Icon(
                            Icons.arrow_forward_rounded, // points the reading way
                            color: accent,
                            size: 22,
                          ),
                        ),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            8,
                            8,
                            14,
                            8,
                          ),
                          decoration: BoxDecoration(
                            color: inkSoft,
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: i == stages.length - 1
                                  ? accent
                                  : Colors.white24,
                              width: i == stages.length - 1 ? 2.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              badge('${i + 1}', accent, size: 26),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FitText(
                                  stages[i],
                                  style: body(16, weight: FontWeight.w600),
                                  maxLines: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  i,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stacked layers; the stack widens towards the base. "Top" and "Base" are written out.
class LayersScene extends SceneBase {
  const LayersScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final layers = strings(scene, 'layers');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: l.explainKickerLayers,
      summary: l.explainLayersSummary(scene.str('title'), layers.join(', ')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(28), 2), 0),
          const SizedBox(height: 14),
          for (var i = 0; i < layers.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: enter(
                context,
                FractionallySizedBox(
                  widthFactor: layers.length == 1
                      ? 1
                      : 0.6 + 0.4 * i / (layers.length - 1),
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: 0.10 + 0.22 * i / math.max(1, layers.length - 1),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: i == layers.length - 1 ? accent : Colors.white30,
                        width: i == layers.length - 1 ? 2.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (i == 0 || i == layers.length - 1)
                          Text(
                            (i == 0 ? l.explainLayersTop : l.explainLayersBase)
                                .toUpperCase(),
                            style: body(
                              13,
                              color: Colors.white70,
                              weight: FontWeight.w700,
                            ).copyWith(letterSpacing: 1.0),
                          ),
                        FitText(
                          layers[i],
                          style: body(17, weight: FontWeight.w600),
                          maxLines: 2,
                        ),
                      ],
                    ),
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

/// Root, branches and leaves, joined by lines.
class TreeScene extends SceneBase {
  const TreeScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final branches = objects(scene, 'branches');
    final n = math.max(1, branches.length);
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: context.l10n.explainKickerTree,
      align: Alignment.center,
      summary: context.l10n.explainTreeSummary(
        scene.str('root'),
        [
          for (final b in branches)
            '${field(b, 'label')} (${(b['leaves'] is List ? (b['leaves'] as List).join(', ') : '')})',
        ].join('; '),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          List leavesOf(Map<String, dynamic> b) =>
              b['leaves'] is List ? b['leaves'] as List : const [];
          // Real text width inside a column: minus the gaps, the panel padding and the border.
          final colW = (c.maxWidth - n * 6) / n - 18 - 10;
          final labels = [for (final b in branches) field(b, 'label')];
          final leaves = [
            for (final b in branches)
              for (final l in leavesOf(b)) '$l',
          ];
          // Columns too narrow for the words: stack the branches one under the other instead.
          final narrow =
              fitFontSize(context, labels, display(15), colW, 12) == null ||
              fitFontSize(context, leaves, body(13), colW, 12) == null;
          if (narrow) return _stacked(context, branches, leavesOf);
          return Column(
            children: [
              enter(
                context,
                panel(
                  accent: accent,
                  strong: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  FitText(
                    scene.str('root'),
                    style: display(22),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    minSize: 16,
                  ),
                ),
                0,
              ),
              SizedBox(
                height: 28,
                width: double.infinity,
                child: CustomPaint(painter: _TreeLines(accent, n)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < branches.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: n > 2 ? 3 : 5,
                        ),
                        child: enter(
                          context,
                          Column(
                            children: [
                              panel(
                                accent: accent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 10,
                                ),
                                FitText(
                                  field(branches[i], 'label'),
                                  style: display(15, height: 1.15),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                ),
                              ),
                              for (final leaf
                                  in (branches[i]['leaves'] is List
                                      ? (branches[i]['leaves'] as List)
                                      : const [])) ...[
                                Container(
                                  width: 2,
                                  height: 8,
                                  color: Colors.white30,
                                ),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: FitText(
                                    '$leaf',
                                    style: body(
                                      13,
                                      color: Colors.white70,
                                      height: 1.2,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          i + 1,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  /// One branch under the other: the label, then its leaves as indented rows.
  Widget _stacked(
    BuildContext context,
    List<Map<String, dynamic>> branches,
    List Function(Map<String, dynamic>) leavesOf,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      enter(
        context,
        panel(
          accent: accent,
          strong: true,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          fit(scene.str('root'), display(22), 2, align: TextAlign.center),
        ),
        0,
      ),
      for (var i = 0; i < branches.length; i++)
        enter(
          context,
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, start: 14),
            child: Container(
              padding: const EdgeInsetsDirectional.only(start: 10),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: accent, width: 2.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  fit(field(branches[i], 'label'), display(16), 2),
                  for (final leaf in leavesOf(branches[i]))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 4,
                        start: 10,
                      ),
                      child: fit('– $leaf', body(14, color: Colors.white70), 2),
                    ),
                ],
              ),
            ),
          ),
          i + 1,
        ),
    ],
  );
}

class _TreeLines extends CustomPainter {
  _TreeLines(this.accent, this.n);
  final Color accent;
  final int n;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final mid = size.height / 2;
    final cx = size.width / 2;
    canvas.drawLine(Offset(cx, 0), Offset(cx, mid), p);
    final first = size.width / n / 2;
    final last = size.width - first;
    canvas.drawLine(Offset(first, mid), Offset(last, mid), p);
    for (var i = 0; i < n; i++) {
      final x = size.width / n * (i + 0.5);
      canvas.drawLine(Offset(x, mid), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(_TreeLines old) => old.accent != accent || old.n != n;
}

/// Stages around a loop with arrowed arcs between them; the number in each badge gives the order.
class CycleScene extends SceneBase {
  const CycleScene({super.key, required super.scene, required super.accent});

  /// The list form of a cycle: numbered stages, and a last row that says it loops back to 1.
  Widget _list(BuildContext context, List<String> stages) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < stages.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: enter(
            context,
            Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 14, 8),
              decoration: BoxDecoration(
                color: inkSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: i == 0 ? accent : Colors.white30,
                  width: i == 0 ? 2.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  badge('${i + 1}', accent, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: fit(stages[i], body(16, weight: FontWeight.w600), 2),
                  ),
                ],
              ),
            ),
            i + 1,
          ),
        ),
      if (stages.isNotEmpty)
        Row(
          children: [
            Icon(Icons.loop_rounded, color: accent, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: fit(
                context.l10n.explainCycleBackTo(1),
                body(14, color: Colors.white70, weight: FontWeight.w700),
                2,
              ),
            ),
          ],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final stages = strings(scene, 'stages');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: l.explainKickerCycle,
      align: Alignment.center,
      summary: l.explainCycleSummary(
        scene.str('title'),
        stages.join(', '),
        stages.isEmpty ? '' : stages.first,
      ),
      child: Column(
        children: [
          enter(context, fit(scene.str('title'), display(26), 2), 0),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              const h = 290.0;
              final n = math.max(1, stages.length);
              // Long labels or a narrow box would make the nodes collide: a plain list instead.
              final longest = stages.fold<int>(
                0,
                (m, e) => math.max(m, e.length),
              );
              if (n > 5 || w < 300 || longest > 8) {
                return _list(context, stages);
              }
              final rx = w / 2 - 66;
              const ry = h / 2 - 28;
              final center = Offset(w / 2, h / 2);
              Offset at(int i) {
                final a = -math.pi / 2 + 2 * math.pi * i / n;
                return center + Offset(rx * math.cos(a), ry * math.sin(a));
              }

              return SizedBox(
                width: w,
                height: h,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CyclePainter(accent, n, rx, ry),
                      ),
                    ),
                    Center(
                      child: Icon(Icons.loop_rounded, color: accent, size: 44),
                    ),
                    for (var i = 0; i < stages.length; i++)
                      Positioned(
                        left: at(i).dx - 60,
                        top: at(i).dy - 24,
                        width: 120,
                        child: enter(
                          context,
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: inkSoft,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: i == 0 ? accent : Colors.white30,
                                width: i == 0 ? 2.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                badge('${i + 1}', accent, size: 24),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: FitText(
                                    stages[i],
                                    style: body(14, weight: FontWeight.w600),
                                    maxLines: 1,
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
            },
          ),
        ],
      ),
    );
  }
}

class _CyclePainter extends CustomPainter {
  _CyclePainter(this.accent, this.n, this.rx, this.ry);
  final Color accent;
  final int n;
  final double rx, ry;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()
      ..color = accent.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    // The ring, dashed, and an arrowhead half-way between each pair of stages.
    const dashes = 48;
    for (var i = 0; i < dashes; i += 2) {
      canvas.drawArc(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        2 * math.pi * i / dashes,
        2 * math.pi / dashes,
        false,
        p,
      );
    }
    final fill = Paint()..color = accent;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + 2 * math.pi * (i + 0.5) / n;
      final pos = c + Offset(rx * math.cos(a), ry * math.sin(a));
      // tangent direction (clockwise on the screen)
      final t = Offset(-rx * math.sin(a), ry * math.cos(a));
      final dir = t / t.distance;
      final nrm = Offset(-dir.dy, dir.dx);
      final path = Path()
        ..moveTo(pos.dx + dir.dx * 9, pos.dy + dir.dy * 9)
        ..lineTo(
          pos.dx - dir.dx * 6 + nrm.dx * 7,
          pos.dy - dir.dy * 6 + nrm.dy * 7,
        )
        ..lineTo(
          pos.dx - dir.dx * 6 - nrm.dx * 7,
          pos.dy - dir.dy * 6 - nrm.dy * 7,
        )
        ..close();
      canvas.drawPath(path, fill);
    }
  }

  @override
  bool shouldRepaint(_CyclePainter old) =>
      old.accent != accent || old.n != n || old.rx != rx || old.ry != ry;
}

/// Dated events on a vertical line; each dot is a number as well (order is explicit).
class TimelineScene extends SceneBase {
  const TimelineScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final events = objects(scene, 'events');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: context.l10n.explainKickerTimeline,
      summary:
          '${scene.str('title')}: ${[for (final e in events) '${field(e, 'when')}, ${field(e, 'what')}'].join('; ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, fit(scene.str('title'), display(28), 2), 0),
          const SizedBox(height: 14),
          for (var i = 0; i < events.length; i++)
            LayoutBuilder(
              builder: (context, c) {
                // FitText cannot sit inside IntrinsicHeight: measure the text width here.
                final style = display(19, height: 1.2);
                final what = glueUnits(field(events[i], 'what'));
                final size = fitFontSize(
                  context,
                  [what],
                  style,
                  c.maxWidth - 44,
                  12,
                );
                return IntrinsicHeight(
                  child: enter(
                    context,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            badge('${i + 1}', accent, size: 30),
                            if (i < events.length - 1)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color: accent.withValues(alpha: 0.6),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  field(events[i], 'when').toUpperCase(),
                                  style: body(
                                    13,
                                    color: Colors.white70,
                                    weight: FontWeight.w700,
                                  ).copyWith(letterSpacing: 1.0),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  what,
                                  style: style.copyWith(fontSize: size ?? 12),
                                  maxLines: size == null ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    i + 1,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
