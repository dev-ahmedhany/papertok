import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../scene_common.dart';
import 'explain_common.dart';

/// A term and its plain-words definition, with an optional example.
class DefinitionScene extends SceneBase {
  const DefinitionScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  @override
  Widget build(BuildContext context) {
    final term = scene.str('term');
    final def = scene.str('definition');
    final example = scene.str('example');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Definition',
      summary: '$term: $def${example.isEmpty ? '' : ' For example: $example'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, Text(term, style: display(40)), 0),
          const SizedBox(height: 10),
          Container(width: 56, height: 4, color: accent),
          const SizedBox(height: 14),
          enter(context, Text(def, style: body(20, height: 1.4)), 1),
          if (example.isNotEmpty) ...[
            const SizedBox(height: 18),
            enter(
              context,
              panel(
                accent: accent,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline_rounded, color: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'For example: $example',
                        style: body(16, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              2,
            ),
          ],
        ],
      ),
    );
  }
}

/// "A is like B": two labelled cards joined by a ≈ sign.
class AnalogyScene extends SceneBase {
  const AnalogyScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final thing = scene.str('thing');
    final analogy = scene.str('analogy');
    final why = scene.str('explanation');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Analogy',
      summary: '$thing is like $analogy. $why',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(
            context,
            panel(accent: accent, Text(thing, style: display(26))),
            0,
          ),
          enter(
            context,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Text('≈', style: display(36, color: accent)),
                  const SizedBox(width: 10),
                  Text('is like', style: body(15, color: Colors.white60)),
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
              Text(analogy, style: display(26)),
            ),
            2,
          ),
          const SizedBox(height: 16),
          enter(context, Text(why, style: body(17, color: Colors.white70)), 3),
        ],
      ),
    );
  }
}

/// Explain like I'm five: a big emoji and a simple sentence in a speech bubble.
class Eli5Scene extends SceneBase {
  const Eli5Scene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final concept = scene.str('concept');
    final simple = scene.str('simple');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: "Explain like I'm five",
      summary: '$concept: $simple',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              enter(
                context,
                Text(scene.str('emoji'), style: const TextStyle(fontSize: 56)),
                0,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: enter(context, Text(concept, style: display(32)), 1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          enter(
            context,
            panel(
              accent: accent,
              strong: true,
              padding: const EdgeInsets.all(18),
              Text('“$simple”', style: body(20, height: 1.4)),
            ),
            2,
          ),
        ],
      ),
    );
  }
}

/// Two or three numbered one-line takeaways.
class TldrScene extends SceneBase {
  const TldrScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final points = strings(scene, 'points');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'TL;DR',
      summary: [
        for (var i = 0; i < points.length; i++) '${i + 1}. ${points[i]}',
      ].join(' '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < points.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: enter(
                context,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    badge('${i + 1}', accent),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(points[i], style: display(24, height: 1.2)),
                      ),
                    ),
                  ],
                ),
                i,
              ),
            ),
        ],
      ),
    );
  }
}

/// One question and its answer, with "Q" and "A" badges (letters, not colours, tell them apart).
class FaqScene extends SceneBase {
  const FaqScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final q = scene.str('question');
    final a = scene.str('answer');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'FAQ',
      summary: 'Question: $q Answer: $a',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(
            context,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge('Q', accent, filled: false, size: 38),
                const SizedBox(width: 14),
                Expanded(child: Text(q, style: display(26, height: 1.2))),
              ],
            ),
            0,
          ),
          const SizedBox(height: 22),
          enter(
            context,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge('A', accent, size: 38),
                const SizedBox(width: 14),
                Expanded(child: Text(a, style: body(20, height: 1.4))),
              ],
            ),
            2,
          ),
        ],
      ),
    );
  }
}

/// Two to four terms with one-line meanings.
class GlossaryScene extends SceneBase {
  const GlossaryScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final terms = objects(scene, 'terms');
    return ExplainFrame(
      scene: scene,
      accent: accent,
      kicker: 'Glossary',
      summary: [
        for (final t in terms) '${field(t, 'term')}: ${field(t, 'meaning')}',
      ].join('. '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          enter(context, Text(scene.str('title'), style: display(30)), 0),
          const SizedBox(height: 14),
          for (var i = 0; i < terms.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: enter(
                context,
                panel(
                  accent: accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        field(terms[i], 'term'),
                        style: display(20, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        field(terms[i], 'meaning'),
                        style: body(15, color: Colors.white70),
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
