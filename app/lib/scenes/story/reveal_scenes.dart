import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'story_common.dart';

/// split_screen: two sides, top and bottom, with a VS badge. A tap puts one side in focus.
class SplitScreenScene extends StoryScene {
  const SplitScreenScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<SplitScreenScene> createState() => _SplitState();
}

class _SplitState extends State<SplitScreenScene> {
  int? focus; // 0 = top, 1 = bottom

  Widget _side(int i, String title, String text) {
    final accent = widget.accent;
    final on = focus == i;
    final dim = focus != null && !on;
    final color = i == 0 ? accent : Colors.white70;
    return Semantics(
      button: true,
      label: context.l10n.coreLabelled(title, text),
      excludeSemantics: true,
      onTap: () => setState(() => focus = on ? null : i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => focus = on ? null : i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: on ? 0.22 : 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: on ? 3 : 1.5),
          ),
          child: Opacity(
            opacity: dim ? 0.75 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      i == 0 ? Icons.looks_one : Icons.looks_two,
                      size: 20,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FloorText(
                        title.toUpperCase(),
                        size: 14,
                        weight: FontWeight.w800,
                        color: i == 0 ? readableAccent(accent) : Colors.white70,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                StoryText(text, style: display(22)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final l = context.l10n;
    return StoryFrame(
      accent: widget.accent,
      caption: s.str('caption'),
      tagIcon: Icons.vertical_split,
      tagLabel: l.storyTagSideBySide,
      hint: l.storyHintTapSide,
      showHint: focus == null,
      child: Column(
        children: [
          _side(0, s.str('left_title'), s.str('left_text')),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l.storyVs,
                  style: display(16, color: Colors.black87),
                ),
              ),
            ),
          ),
          _side(1, s.str('right_title'), s.str('right_text')),
        ],
      ),
    );
  }
}

/// question: an open question; a tap (or the end of the voice line) shows the answer.
class QuestionScene extends StoryScene {
  const QuestionScene({super.key, required super.scene, required super.accent});
  @override
  State<QuestionScene> createState() => _QuestionState();
}

class _QuestionState extends State<QuestionScene> with Reveals {
  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.help,
      tagLabel: l.storyQuestion,
      hint: l.storyHintTapAnswerReveal,
      showHint: !revealed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: revealed ? null : reveal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StoryText(s.str('question'), style: display(30)),
            const SizedBox(height: 20),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 450),
              opacity: revealed ? 1 : 0,
              child: ExcludeSemantics(
                excluding: !revealed,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent, width: 2.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FloorText(
                        l.storyAnswer.toUpperCase(),
                        weight: FontWeight.w800,
                        color: readableAccent(accent),
                        letterSpacing: 1.5,
                      ),
                      const SizedBox(height: 6),
                      StoryText(
                        s.str('answer'),
                        style: body(20, weight: FontWeight.w600),
                      ),
                    ],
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

/// surprise_fact: a closed gift card; a tap opens it and shows the fact.
class SurpriseFactScene extends StoryScene {
  const SurpriseFactScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<SurpriseFactScene> createState() => _SurpriseState();
}

class _SurpriseState extends State<SurpriseFactScene> with Reveals {
  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final reduce = reduceMotion(context);
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.card_giftcard,
      tagLabel: l.storyTagSurprise,
      hint: l.storyHintTapOpen,
      showHint: !revealed,
      align: Alignment.center,
      child: Semantics(
        button: !revealed,
        label: revealed ? s.str('fact') : l.storyClosedGift(s.str('teaser')),
        excludeSemantics: true,
        onTap: reveal,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: revealed ? null : reveal,
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 240),
            padding: const EdgeInsets.all(22),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: revealed ? 0.22 : 0.1),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: accent, width: revealed ? 3 : 2),
            ),
            child: AnimatedSwitcher(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              child: revealed
                  ? Column(
                      key: const ValueKey('open'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: accent, size: 34),
                        const SizedBox(height: 10),
                        StoryText(
                          s.str('fact'),
                          textAlign: TextAlign.center,
                          style: display(26),
                        ),
                      ],
                    )
                  : Column(
                      key: const ValueKey('closed'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.card_giftcard, color: accent, size: 64),
                        const SizedBox(height: 12),
                        StoryText(
                          s.str('teaser'),
                          textAlign: TextAlign.center,
                          style: display(24),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// recap: the main points tick in one after another; a tap shows them all.
class RecapScene extends StoryScene {
  const RecapScene({super.key, required super.scene, required super.accent});
  @override
  State<RecapScene> createState() => _RecapState();
}

class _RecapState extends State<RecapScene> with Sequence {
  late final items = stringList(widget.scene, 'items');
  @override
  int get total => items.isEmpty ? 1 : items.length;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: widget.scene.str('caption'),
      tagIcon: Icons.checklist,
      tagLabel: l.storyTagRecap,
      hint: l.storyHintShowAll,
      showHint: shown < total,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: shown < total ? showAll : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StoryText(widget.scene.str('title'), style: display(28)),
            const SizedBox(height: 16),
            for (var i = 0; i < items.length; i++)
              AnimatedOpacity(
                duration: const Duration(milliseconds: 350),
                opacity: i < shown ? 1 : 0.18,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          i < shown
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: i < shown
                              ? roleColor('positive', accent)
                              : Colors.white54,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StoryText(
                          '${i + 1}. ${items[i]}',
                          style: body(20, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// did_you_know: a fact, with an optional "tell me more" a tap away.
class DidYouKnowScene extends StoryScene {
  const DidYouKnowScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<DidYouKnowScene> createState() => _DidYouKnowState();
}

class _DidYouKnowState extends State<DidYouKnowScene> with Reveals {
  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final more = s.str('more');
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.lightbulb,
      tagLabel: l.storyTagDidYouKnow,
      hint: more.isEmpty ? null : l.storyHintTapMore,
      showHint: !revealed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: revealed || more.isEmpty ? null : reveal,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              animateIn(
                context,
                Icon(Icons.lightbulb, size: 54, color: accent),
                [
                  ScaleEffect(
                    begin: const Offset(0.2, 0.2),
                    duration: 500.ms,
                    curve: Curves.elasticOut,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              StoryText(s.str('fact'), style: display(28)),
              if (more.isNotEmpty) ...[
                const SizedBox(height: 14),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 450),
                  opacity: revealed ? 1 : 0,
                  child: Container(
                    padding: const EdgeInsetsDirectional.only(start: 14),
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(color: accent, width: 4),
                      ),
                    ),
                    child: StoryText(
                      more,
                      style: body(
                        19,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// next_step: one thing to do next (read, try, ask or share), with an optional https link.
class NextStepScene extends StoryScene {
  const NextStepScene({super.key, required super.scene, required super.accent});
  @override
  State<NextStepScene> createState() => _NextStepState();
}

class _NextStepState extends State<NextStepScene> {
  static const _icons = {
    'read': Icons.menu_book,
    'try': Icons.play_circle,
    'ask': Icons.forum,
    'share': Icons.ios_share,
  };
  static String _label(AppLocalizations l, String kind) => switch (kind) {
    'try' => l.storyNextTry,
    'ask' => l.storyNextAsk,
    'share' => l.storyNextShare,
    _ => l.storyNextRead,
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final kind = _icons.containsKey(s.str('kind')) ? s.str('kind') : 'read';
    final url = s.str('url');
    final l = context.l10n;
    final label = s.str('label').isEmpty ? _label(l, kind) : s.str('label');
    // SceneBody may have scaled the scene down: grow the button text so it stays ~12px.
    void open() {
      final uri = Uri.tryParse(url);
      if (uri != null && uri.scheme == 'https') {
        launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }

    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.arrow_forward,
      tagLabel: l.storyTagNextStep,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            animateIn(
              context,
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: accent, width: 2),
                ),
                child: Icon(_icons[kind], size: 46, color: accent),
              ),
              [
                ScaleEffect(
                  begin: const Offset(0.3, 0.3),
                  duration: 500.ms,
                  curve: Curves.elasticOut,
                ),
              ],
            ),
            const SizedBox(height: 16),
            StoryText(s.str('title'), style: display(30)),
            const SizedBox(height: 8),
            StoryText(
              s.str('action'),
              style: body(20, color: Colors.white.withValues(alpha: 0.85)),
            ),
            if (url.isNotEmpty) ...[
              const SizedBox(height: 18),
              Builder(
                builder: (context) {
                  // StoryFrame's scale is only visible below it, hence the Builder.
                  final k = StoryScale.of(context);
                  final labelPx = math.min(18 * 1.6, math.max(18.0, 12.5 / k));
                  return Semantics(
                    button: true,
                    label: label,
                    excludeSemantics: true,
                    onTap: open,
                    child: GestureDetector(
                      onTap: open,
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: math.max(48, 46 / k),
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: StoryText(
                                label,
                                maxLines: 4,
                                style: body(labelPx, weight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.open_in_new, size: math.max(18, 14 / k)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
