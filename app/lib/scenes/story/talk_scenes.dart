import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../scene_common.dart';
import 'story_common.dart';

/// dialogue: a researcher and a skeptic trade lines. They appear one by one; a tap shows the next.
class DialogueScene extends StoryScene {
  const DialogueScene({super.key, required super.scene, required super.accent});
  @override
  State<DialogueScene> createState() => _DialogueState();
}

class _DialogueState extends State<DialogueScene> with Sequence {
  late final lines = objectList(widget.scene, 'lines');
  @override
  int get total => lines.isEmpty ? 1 : lines.length;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    return StoryFrame(
      accent: accent,
      caption: widget.scene.str('caption'),
      tagIcon: Icons.forum,
      tagLabel: 'Researcher vs skeptic',
      hint: 'Tap for the next line',
      showHint: shown < total,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: shown < total ? next : null,
        child: Column(
          children: [
            for (var i = 0; i < lines.length; i++) _bubble(i, lines[i], accent),
          ],
        ),
      ),
    );
  }

  Widget _bubble(int i, Map<String, dynamic> line, Color accent) {
    final researcher = line['who'] != 'skeptic';
    final visible = i < shown;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      opacity: visible ? 1 : 0,
      child: ExcludeSemantics(
        excluding: !visible,
        child: Align(
          alignment: researcher ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            margin: EdgeInsets.only(
              bottom: 10,
              left: researcher ? 0 : 36,
              right: researcher ? 36 : 10,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: researcher
                  ? accent.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(researcher ? 4 : 18),
                bottomRight: Radius.circular(researcher ? 18 : 4),
              ),
              border: Border.all(
                color: researcher ? accent : Colors.white38,
                width: researcher ? 2 : 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      researcher ? Icons.science : Icons.help_outline,
                      size: 16,
                      color: researcher
                          ? readableAccent(accent)
                          : Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FloorText(
                        researcher ? 'RESEARCHER' : 'SKEPTIC',
                        size: 12,
                        weight: FontWeight.w800,
                        color: researcher
                            ? readableAccent(accent)
                            : Colors.white70,
                        letterSpacing: 1.3,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                StoryText(
                  '${line['text'] ?? ''}',
                  style: body(18, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// headline: a newspaper-style front page card.
class HeadlineScene extends SceneBase {
  const HeadlineScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final source = scene.str('source');
    return StoryFrame(
      accent: accent,
      caption: scene.str('caption'),
      tagIcon: Icons.newspaper,
      tagLabel: 'Headline',
      child: animateIn(
        context,
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            border: Border(
              top: BorderSide(color: accent, width: 6),
              bottom: const BorderSide(color: Colors.white30, width: 1.5),
            ),
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FloorText(
                  scene.str('kicker').toUpperCase(),
                  size: 14,
                  weight: FontWeight.w800,
                  color: readableAccent(accent),
                  letterSpacing: 2,
                ),
                const SizedBox(height: 12),
                StoryText(scene.str('headline'), style: display(34, height: 1.08)),
                if (source.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(color: Colors.white24, height: 1),
                  const SizedBox(height: 10),
                  StoryText('— $source', style: body(15, color: Colors.white70)),
                ],
              ],
            ),
          ),
        ),
        [
          FadeEffect(duration: 500.ms),
          SlideEffect(begin: const Offset(0, 0.06), duration: 500.ms),
        ],
      ),
    );
  }
}

/// takeaway: the one thing to remember.
class TakeawayScene extends SceneBase {
  const TakeawayScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final detail = scene.str('detail');
    return StoryFrame(
      accent: accent,
      caption: scene.str('caption'),
      tagIcon: Icons.flag,
      tagLabel: 'Takeaway',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            animateIn(
              context,
              Icon(
                Icons.check_circle,
                size: 56,
                color: roleColor('positive', accent),
              ),
              [
                ScaleEffect(
                  begin: const Offset(0, 0),
                  duration: 500.ms,
                  curve: Curves.elasticOut,
                ),
              ],
            ),
            const SizedBox(height: 16),
            animateIn(context, StoryText(scene.str('text'), style: display(32)), [
              FadeEffect(duration: 500.ms),
              SlideEffect(begin: const Offset(0, 0.08), duration: 500.ms),
            ], delay: 250.ms),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 14),
              animateIn(
                context,
                StoryText(
                  detail,
                  style: body(19, color: Colors.white.withValues(alpha: 0.82)),
                ),
                [FadeEffect(duration: 500.ms)],
                delay: 700.ms,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// hot_take: a bold claim; a tap shows what the paper actually supports (a verdict with icon and words).
class HotTakeScene extends StoryScene {
  const HotTakeScene({super.key, required super.scene, required super.accent});
  @override
  State<HotTakeScene> createState() => _HotTakeState();
}

class _HotTakeState extends State<HotTakeScene> with Reveals {
  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final verdict = s.str('verdict');
    final (IconData icon, String word, String role) = switch (verdict) {
      'supported' => (Icons.check_circle, 'The paper backs it up', 'positive'),
      'unsupported' => (
        Icons.cancel,
        'The paper does not back it up',
        'negative',
      ),
      _ => (Icons.help, 'Only partly backed up', 'neutral'),
    };
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.local_fire_department,
      tagLabel: 'Hot take',
      hint: 'Tap for the verdict',
      showHint: !revealed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: revealed ? null : reveal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StoryText('“${s.str('claim')}”', style: display(30)),
            const SizedBox(height: 20),
            VerdictLine(
              visible: revealed,
              icon: icon,
              title: word,
              color: roleColor(role, accent),
              detail: s.str('evidence'),
            ),
          ],
        ),
      ),
    );
  }
}

/// countdown: 3 · 2 · 1, then the result. A tap skips to it.
class CountdownScene extends StoryScene {
  const CountdownScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<CountdownScene> createState() => _CountdownState();
}

class _CountdownState extends State<CountdownScene> {
  late int from = numberOf(widget.scene, 'from', 3).toInt().clamp(2, 5);
  late int n = from;
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      n = 0;
      return;
    }
    final every = Duration(
      milliseconds: (autoRevealDelay(widget.scene).inMilliseconds / from)
          .round()
          .clamp(500, 1000),
    );
    _timer = Timer.periodic(every, (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (n <= 0) {
      _timer?.cancel();
    } else {
      setState(() => n--);
    }
  }

  void _skip() {
    _timer?.cancel();
    if (mounted) setState(() => n = 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final done = n <= 0;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.timer,
      tagLabel: 'Countdown',
      hint: 'Tap to skip',
      showHint: !done,
      align: Alignment.center,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: done ? null : _skip,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              StoryText(
                s.str('label'),
                textAlign: TextAlign.center,
                style: display(24),
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 150),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (c, a) => ScaleTransition(
                    scale: a,
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  child: done
                      ? Container(
                          key: const ValueKey('result'),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: StoryText(
                            s.str('result'),
                            textAlign: TextAlign.center,
                            style: display(
                              40,
                              color: roleColor('positive', accent),
                            ),
                          ),
                        )
                      : Container(
                          key: ValueKey(n),
                          height: 150,
                          alignment: Alignment.center,
                          child: Text(
                            '$n',
                            style: display(120, color: accent, height: 1),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// emoji_burst: one emoji bursts out in all directions; a tap bursts again.
class EmojiBurstScene extends StoryScene {
  const EmojiBurstScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<EmojiBurstScene> createState() => _EmojiBurstState();
}

class _EmojiBurstState extends State<EmojiBurstScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!reduceMotion(context)) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final emoji = s.str('emoji');
    final reduce = reduceMotion(context);
    return StoryFrame(
      accent: widget.accent,
      caption: s.str('caption'),
      tagIcon: Icons.celebration,
      tagLabel: 'Boom',
      hint: 'Tap to burst again',
      showHint: !reduce,
      align: Alignment.center,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: reduce ? null : () => _c.forward(from: 0),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              SizedBox(
                height: 230,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) {
                    final t = Curves.easeOutCubic.transform(_c.value);
                    return Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (!reduce)
                          for (var i = 0; i < 12; i++)
                            Transform.translate(
                              offset: Offset.fromDirection(
                                i * math.pi / 6 + 0.3,
                                20 + t * (i.isEven ? 120 : 85),
                              ),
                              child: Opacity(
                                opacity: (1 - _c.value).clamp(0.0, 1.0),
                                child: Text(
                                  emoji,
                                  style: TextStyle(
                                    fontSize: 22 + (i % 3) * 6,
                                    fontFamilyFallback: emojiFonts,
                                  ),
                                ),
                              ),
                            ),
                        Transform.scale(
                          scale: reduce
                              ? 1
                              : 0.7 +
                                    0.5 *
                                        Curves.elasticOut.transform(
                                          math.min(1.0, _c.value * 1.6),
                                        ),
                          child: Text(
                            emoji,
                            style: const TextStyle(
                              fontSize: 96,
                              fontFamilyFallback: emojiFonts,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              StoryText(
                s.str('text'),
                textAlign: TextAlign.center,
                style: display(26),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
