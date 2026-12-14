import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'meta_common.dart';

/// A numbered list: the paper's open questions, its next steps, or its method steps.
class _NumberedList extends StatelessWidget {
  const _NumberedList({required this.items, required this.accent});

  final List<String> items;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
          child: animateIn(
            context,
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '${i + 1}.',
                    style: body(
                      19,
                      color: metaTextAccent(accent),
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: MetaText(
                    items[i],
                    style: body(
                      19,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ],
            ),
            [
              FadeEffect(duration: 400.ms),
              SlideEffect(
                begin: const Offset(0, 0.15),
                end: Offset.zero,
                duration: 400.ms,
              ),
            ],
            delay: (200 * i).ms,
          ),
        ),
    ],
  );
}

/// Open questions the paper leaves unanswered.
class OpenQuestionsScene extends SceneBase {
  const OpenQuestionsScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final questions = metaStrs(scene, 'questions');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: questions.join('. '),
      child: MetaCard(
        accent: accent,
        child: _NumberedList(items: questions, accent: accent),
      ),
    );
  }
}

/// What the authors plan to do next.
class FutureWorkScene extends SceneBase {
  const FutureWorkScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final items = metaStrs(scene, 'items');
    final headline = scene.str('headline');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$headline. ${items.join('. ')}',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(
              headline,
              style: display(
                metaSz(context, 24),
                color: metaTextAccent(accent),
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      // a "next" arrow: it points the reading way
                      Directionality.of(context) == TextDirection.rtl
                          ? '←'
                          : '→',
                      style: body(
                        metaSz(context, 19),
                        color: metaTextAccent(accent),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetaText(
                        items[i],
                        style: body(
                          19,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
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

/// The method as two to four short steps, in order.
class MethodRecipeScene extends SceneBase {
  const MethodRecipeScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final steps = metaStrs(scene, 'steps');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '${scene.str('title')}. ${steps.join(', ')}',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(scene.str('title'), style: display(metaSz(context, 24))),
            const SizedBox(height: 14),
            _NumberedList(items: steps, accent: accent),
          ],
        ),
      ),
    );
  }
}

/// Can you rerun the work? The status is written out in words, not only shown in a colour.
class ReproducibilityScene extends SceneBase {
  const ReproducibilityScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  /// The status in words (an unknown status is shown as the server sent it).
  static String statusText(AppLocalizations l, String status) =>
      switch (status) {
        'code_released' => l.metaReproReleased,
        'partial' => l.metaReproPartial,
        'not_released' => l.metaReproNotReleased,
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = scene.str('status');
    final word = statusText(l, status);
    final detail = scene.str('detail');
    final color = status == 'code_released'
        ? metaRoleColor('positive', accent)
        : status == 'not_released'
        ? metaRoleColor('negative', accent)
        : metaRoleColor('neutral', accent);
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$word. $detail',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(
              l.metaReproQuestion,
              style: body(16, color: Colors.white.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 6),
            MetaText(
              '${metaRoleMark(status == 'code_released'
                  ? 'positive'
                  : status == 'not_released'
                  ? 'negative'
                  : 'neutral')}  $word',
              style: display(metaSz(context, 26), color: color),
            ),
            const SizedBox(height: 10),
            MetaText(
              detail,
              style: body(
                metaSz(context, 18),
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A privacy, safety or fairness point.
class EthicsNoteScene extends SceneBase {
  const EthicsNoteScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final note = scene.str('note');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: context.l10n.metaEthicsSummary(note),
      child: MetaCard(
        accent: accent,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(Icons.health_and_safety, color: accent, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: MetaText(
                note,
                style: body(
                  metaSz(context, 19),
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the work sits in its field: a field name and one sentence of context.
class FieldContextScene extends SceneBase {
  const FieldContextScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final field = scene.str('field');
    final context_ = scene.str('context');
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$field. $context_',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(
              field.toUpperCase(),
              style: body(
                15,
                color: metaTextAccent(accent),
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            MetaText(context_, style: display(22)),
          ],
        ),
      ),
    );
  }
}

/// Points to another reel. Opening another reel from a scene is not wired in the app yet, so the
/// card shows the id and why, and says so, rather than a button that does nothing.
class RelatedReelScene extends SceneBase {
  const RelatedReelScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final id = scene.str('paper_id');
    final title = scene.str('title');
    final why = scene.str('why');
    final paper = context.l10n.metaPaperId(id);
    return MetaFrame(
      scene: scene,
      accent: accent,
      summary: '$title. $why. $paper',
      child: MetaCard(
        accent: accent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MetaText(title, style: display(metaSz(context, 24), color: accent)),
            const SizedBox(height: 8),
            MetaText(
              why,
              style: body(
                metaSz(context, 18),
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 10),
            MetaText(
              paper,
              style: body(15, color: Colors.white.withValues(alpha: 0.78)),
            ),
          ],
        ),
      ),
    );
  }
}
