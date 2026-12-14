import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'meta_common.dart';

/// A small table of scores. Bars show the size, the text shows the number, and the best row is
/// marked with a filled dot and bold text, so the highlight never depends on colour alone.
class BenchmarkTableScene extends SceneBase {
  const BenchmarkTableScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final rows = metaObjs(scene, 'rows');
    final metric = scene.str('metric');
    final top = rows.fold<double>(
      0,
      (m, r) => metaNum(r['score']) > m ? metaNum(r['score']) : m,
    );
    final summary = rows.map((r) => '${r['name']} ${r['score']}').join(', ');
    // Rows slide in from the reading start side.
    final from = Directionality.of(context) == TextDirection.rtl ? 0.05 : -0.05;
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$metric: $summary',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(metric, style: display(20, color: metaTextAccent(accent))),
            const SizedBox(height: 12),
            for (var i = 0; i < rows.length; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                child: animateIn(
                  context,
                  _BenchmarkRow(
                    name: '${rows[i]['name']}',
                    score: metaNum(rows[i]['score']),
                    top: top,
                    best: rows[i]['highlight'] == true,
                    accent: accent,
                  ),
                  [
                    FadeEffect(duration: 400.ms),
                    SlideEffect(
                      begin: Offset(from, 0),
                      end: Offset.zero,
                      duration: 400.ms,
                    ),
                  ],
                  delay: (150 * i).ms,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BenchmarkRow extends StatelessWidget {
  const _BenchmarkRow({
    required this.name,
    required this.score,
    required this.top,
    required this.best,
    required this.accent,
  });

  final String name;
  final double score;
  final double top;
  final bool best;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fraction = top <= 0 ? 0.0 : (score / top).clamp(0.0, 1.0);
    final text = fmtScore(score);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              best ? '●' : '○',
              style: body(16, color: metaTextAccent(accent)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetaText(
                name,
                style: body(
                  16,
                  color: Colors.white,
                  weight: best ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              text,
              style: display(
                18,
                color: best
                    ? metaTextAccent(accent)
                    : Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 10,
            color: best ? accent : Colors.white.withValues(alpha: 0.6),
            backgroundColor: Colors.white.withValues(alpha: 0.12),
          ),
        ),
      ],
    );
  }
}

/// 84.5 -> "84.5", 79 -> "79" (what the abstract wrote).
String fmtScore(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// One headline number, large, with the label under it.
class ResultHighlightScene extends SceneBase {
  const ResultHighlightScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final value = scene.str('value');
    final label = scene.str('label');
    final context_ = scene.str('context');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$value $label${context_.isEmpty ? '' : '. $context_'}',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: display(metaSz(context, 64) - 6, color: accent),
              ),
            ),
            const SizedBox(height: 8),
            MetaText(label, style: display(22)),
            if (context_.isNotEmpty) ...[
              const SizedBox(height: 10),
              MetaText(
                context_,
                style: body(16, color: Colors.white.withValues(alpha: 0.9)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// How much compute training took: the number, then what it was used for.
class ComputeCostScene extends SceneBase {
  const ComputeCostScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final value = scene.str('value');
    final label = scene.str('label');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$value. $label',
      child: MetaCard(
        accent: accent,
        child: Row(
          children: [
            Icon(Icons.memory, color: accent, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(value, style: display(40)),
                  ),
                  const SizedBox(height: 6),
                  MetaText(
                    label,
                    style: body(
                      16,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One honest limit: a headline, the detail, and a role mark (▼ for a negative limit) with its colour.
class LimitationScene extends SceneBase {
  const LimitationScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final role = scene.str('role');
    final headline = scene.str('headline');
    final detail = scene.str('detail');
    final color = metaRoleColor(role, accent);
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n.metaLimitSummary(headline, detail),
      child: MetaCard(
        accent: accent,
        borderColor: color,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(metaRoleMark(role), style: body(20, color: color)),
                const SizedBox(width: 10),
                Expanded(
                  child: MetaText(
                    headline,
                    style: display(metaSz(context, 26), color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MetaText(
              detail,
              style: body(
                metaSz(context, 17),
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
