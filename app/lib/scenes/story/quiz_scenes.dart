import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'story_common.dart';

/// quiz: a question with 2-4 options. A tap picks one and shows the answer; untouched, it shows the answer itself.
class QuizScene extends StoryScene {
  const QuizScene({super.key, required super.scene, required super.accent});
  @override
  State<QuizScene> createState() => _QuizState();
}

class _QuizState extends State<QuizScene> with Reveals {
  int? picked;

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final options = stringList(s, 'options');
    final answer = numberOf(s, 'answer').toInt();
    final right = picked == answer;
    final l = context.l10n;
    return StoryFrame(
      accent: widget.accent,
      caption: s.str('caption'),
      tagIcon: Icons.quiz,
      tagLabel: l.storyTagQuiz,
      hint: l.storyHintTapAnswer,
      showHint: !revealed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoryText(s.str('question'), style: display(26)),
          const SizedBox(height: 16),
          for (var i = 0; i < options.length; i++)
            OptionTile(
              text: options[i],
              letter: letters[i % 4],
              accent: widget.accent,
              state: !revealed
                  ? TileState.idle
                  : i == answer
                  ? TileState.correct
                  : i == picked
                  ? TileState.wrong
                  : TileState.dim,
              onTap: revealed
                  ? null
                  : () {
                      setState(() => picked = i);
                      reveal();
                    },
            ),
          VerdictLine(
            visible: revealed,
            icon: picked == null || right ? Icons.check_circle : Icons.cancel,
            title: picked == null
                ? l.storyQuizTheAnswer
                : (right ? l.storyQuizCorrect : l.storyQuizNotQuite),
            color: roleColor(
              picked == null || right ? 'positive' : 'negative',
              widget.accent,
            ),
            detail: s.str('explain'),
          ),
        ],
      ),
    );
  }
}

/// true_false: a statement and two big buttons.
class TrueFalseScene extends StoryScene {
  const TrueFalseScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<TrueFalseScene> createState() => _TrueFalseState();
}

class _TrueFalseState extends State<TrueFalseScene> with Reveals {
  bool? picked;

  Widget _button(bool value) {
    final l = context.l10n;
    final word = value ? l.storyTrue : l.storyFalse;
    final answer = widget.scene.data['answer'] == true;
    final good = roleColor('positive', widget.accent);
    final bad = roleColor('negative', widget.accent);
    final isAnswer = value == answer;
    final state = !revealed
        ? TileState.idle
        : isAnswer
        ? TileState.correct
        : picked == value
        ? TileState.wrong
        : TileState.dim;
    final color = state == TileState.correct
        ? good
        : (state == TileState.wrong ? bad : Colors.white54);
    return Expanded(
      child: Semantics(
        button: !revealed,
        label: word,
        excludeSemantics: true,
        onTap: revealed ? null : () => _pick(value),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: revealed ? null : () => _pick(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: EdgeInsetsDirectional.only(
              start: value ? 0 : 6,
              end: value ? 6 : 0,
            ),
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: color.withValues(
                alpha: state == TileState.idle || state == TileState.dim
                    ? 0.06
                    : 0.22,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: color,
                width: state == TileState.correct || state == TileState.wrong
                    ? 3
                    : 1.5,
              ),
            ),
            child: Opacity(
              opacity: state == TileState.dim ? 0.5 : 1,
              child: Column(
                children: [
                  Icon(
                    value ? Icons.check : Icons.close,
                    size: 34,
                    color: color == Colors.white54 ? Colors.white : color,
                  ),
                  const SizedBox(height: 4),
                  StoryText(word, style: display(22)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _pick(bool v) {
    setState(() => picked = v);
    reveal();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final answer = s.data['answer'] == true;
    final right = picked == null || picked == answer;
    final l = context.l10n;
    return StoryFrame(
      accent: widget.accent,
      caption: s.str('caption'),
      tagIcon: Icons.rule,
      tagLabel: l.storyTagTrueFalse,
      hint: l.storyHintTapTrueFalse,
      showHint: !revealed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoryText(s.str('statement'), style: display(26)),
          const SizedBox(height: 18),
          Row(children: [_button(true), _button(false)]),
          const SizedBox(height: 16),
          VerdictLine(
            visible: revealed,
            icon: right ? Icons.check_circle : Icons.cancel,
            title: answer ? l.storyItIsTrue : l.storyItIsFalse,
            color: roleColor(right ? 'positive' : 'negative', widget.accent),
            detail: s.str('explain'),
          ),
        ],
      ),
    );
  }
}

/// poll: pick an option. Votes are local only: nothing is sent anywhere.
class PollScene extends StoryScene {
  const PollScene({super.key, required super.scene, required super.accent});
  @override
  State<PollScene> createState() => _PollState();
}

class _PollState extends State<PollScene> {
  int? picked;

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final options = stringList(s, 'options');
    final l = context.l10n;
    return StoryFrame(
      accent: widget.accent,
      caption: s.str('caption'),
      tagIcon: Icons.how_to_vote,
      tagLabel: l.storyTagPoll,
      hint: picked == null ? l.storyHintTapVote : l.storyPollLocal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoryText(s.str('question'), style: display(26)),
          const SizedBox(height: 16),
          for (var i = 0; i < options.length; i++)
            OptionTile(
              text: options[i],
              letter: letters[i % 4],
              accent: widget.accent,
              state: picked == i
                  ? TileState.picked
                  : (picked == null ? TileState.idle : TileState.dim),
              onTap: () => setState(() => picked = i),
            ),
        ],
      ),
    );
  }
}

/// guess_number: drag a slider, lock in, see the real number and how far off you were.
class GuessNumberScene extends StoryScene {
  const GuessNumberScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<GuessNumberScene> createState() => _GuessState();
}

class _GuessState extends State<GuessNumberScene> with Reveals {
  double? guess;
  bool locked = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final answer = numberOf(s, 'answer').toDouble();
    var low = numberOf(s, 'low').toDouble();
    var high = numberOf(s, 'high', answer * 2).toDouble();
    if (high <= low) high = low + 1;
    final value = (guess ?? (low + high) / 2).clamp(low, high);
    final unit = s.str('unit');
    final diff = value - answer;
    final accent = widget.accent;
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.tune,
      tagLabel: l.storyTagGuess,
      hint: l.storyHintDragLock,
      showHint: !revealed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoryText(s.str('question'), style: display(24)),
          const SizedBox(height: 14),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                revealed
                    ? '${fmtNumber(answer)}$unit'
                    : '${fmtNumber(value)}$unit',
                style: display(
                  64,
                  color: revealed ? roleColor('positive', accent) : accent,
                  height: 1,
                ),
              ),
            ),
          ),
          Semantics(
            slider: true,
            label: l.storyYourGuess,
            value: '${fmtNumber(value)}$unit',
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 8,
                thumbSize: const WidgetStatePropertyAll(Size(28, 28)),
                activeTrackColor: accent,
                inactiveTrackColor: Colors.white30,
                thumbColor: accent,
                disabledActiveTrackColor: accent,
                disabledInactiveTrackColor: Colors.white30,
                disabledThumbColor: accent,
              ),
              child: Slider(
                value: value.toDouble(),
                min: low,
                max: high,
                onChanged: revealed ? null : (v) => setState(() => guess = v),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FloorText(
                  '${fmtNumber(low)}$unit',
                  maxLines: 1,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FloorText(
                  '${fmtNumber(high)}$unit',
                  maxLines: 1,
                  align: TextAlign.end,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!revealed)
            Semantics(
              button: true,
              label: l.storyLockInGuess,
              excludeSemantics: true,
              onTap: () {
                setState(() => locked = true);
                reveal();
              },
              child: GestureDetector(
                onTap: () {
                  setState(() => locked = true);
                  reveal();
                },
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: StoryText(
                      l.storyLockIn,
                      style: body(18, weight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            )
          else
            VerdictLine(
              visible: revealed,
              icon: locked && diff != 0
                  ? (diff > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down)
                  : Icons.check_circle,
              title: !locked
                  ? l.storyRealNumber
                  : diff == 0
                  ? l.storySpotOn
                  : l.storyGuessOff(
                      '${diff > 0 ? '▲ +' : '▼ −'}${fmtNumber(diff.abs())}$unit',
                    ),
              color: roleColor(
                locked && diff != 0 ? 'neutral' : 'positive',
                accent,
              ),
              detail: s.str('explain'),
            ),
        ],
      ),
    );
  }
}

/// flip_card: tap to turn the card over; untouched, it turns by itself.
class FlipCardScene extends StoryScene {
  const FlipCardScene({super.key, required super.scene, required super.accent});
  @override
  State<FlipCardScene> createState() => _FlipState();
}

class _FlipState extends State<FlipCardScene> with Reveals {
  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final reduce = reduceMotion(context);
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.flip,
      tagLabel: l.storyTagFlipCard,
      hint: l.storyHintTapCard,
      showHint: !revealed,
      align: Alignment.center,
      child: Semantics(
        button: true,
        label: revealed
            ? l.storyCardBack(s.str('back'))
            : l.storyCardFront(s.str('front')),
        excludeSemantics: true,
        onTap: _toggle,
        child: GestureDetector(
          onTap: _toggle,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: revealed ? 1 : 0),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
            builder: (_, t, _) {
              final back = t > 0.5;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(math.pi * t),
                child: Transform.flip(
                  flipX: back, // keep the back face readable
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 230),
                    padding: const EdgeInsets.all(22),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: back
                          ? accent.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: back ? accent : Colors.white30,
                        width: back ? 3 : 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FloorText(
                          (back ? l.storyAnswer : l.storyQuestion)
                              .toUpperCase(),
                          weight: FontWeight.w800,
                          color: back ? readableAccent(accent) : Colors.white70,
                          letterSpacing: 1.6,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 10),
                        StoryText(
                          back ? s.str('back') : s.str('front'),
                          textAlign: TextAlign.center,
                          style: display(back ? 24 : 28),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _toggle() {
    setState(() => revealed = !revealed);
  }
}

/// slider_compare: drag the handle from "before" to "now"; untouched, it slides over by itself.
class SliderCompareScene extends StoryScene {
  const SliderCompareScene({
    super.key,
    required super.scene,
    required super.accent,
  });
  @override
  State<SliderCompareScene> createState() => _SliderCompareState();
}

class _SliderCompareState extends State<SliderCompareScene> with Reveals {
  double? dragPos; // 0 = before, 1 = now, while the finger is on the handle

  @override
  Widget build(BuildContext context) {
    final s = widget.scene;
    final accent = widget.accent;
    final reduce = reduceMotion(context);
    final target = dragPos ?? (revealed ? 1.0 : 0.0);
    final l = context.l10n;
    return StoryFrame(
      accent: accent,
      caption: s.str('caption'),
      tagIcon: Icons.compare,
      tagLabel: s.str('title').isEmpty ? l.storyTagBeforeNow : s.str('title'),
      hint: l.storyHintDragHandle,
      showHint: !revealed,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: target),
        duration: reduce || dragPos != null
            ? Duration.zero
            : const Duration(milliseconds: 900),
        curve: Curves.easeInOutCubic,
        builder: (_, pos, _) {
          final now = pos >= 0.5;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    // start/end: in Arabic the slider (and "before") starts on the right
                    child: _label(s.str('before_label'), !now, TextAlign.start),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _label(s.str('after_label'), now, TextAlign.end),
                  ),
                ],
              ),
              Semantics(
                slider: true,
                label: l.storyVersus(
                  s.str('before_label'),
                  s.str('after_label'),
                ),
                value: now ? s.str('after_label') : s.str('before_label'),
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 8,
                    thumbSize: const WidgetStatePropertyAll(Size(14, 44)),
                    inactiveTrackColor: Colors.white30,
                    disabledInactiveTrackColor: Colors.white30,
                  ),
                  child: Slider(
                    value: pos.clamp(0.0, 1.0),
                    activeColor: accent,
                    inactiveColor: Colors.white24,
                    onChanged: (v) => setState(() {
                      dragPos = v;
                      if (v >= 0.5) reveal();
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                child: Container(
                  key: ValueKey(now),
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 150),
                  padding: const EdgeInsets.all(18),
                  alignment: AlignmentDirectional.centerStart,
                  decoration: BoxDecoration(
                    color: now ? accent.withValues(alpha: 0.18) : inkSoft,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: now ? accent : Colors.white30,
                      width: now ? 3 : 1.5,
                    ),
                  ),
                  child: StoryText(
                    now ? s.str('after') : s.str('before'),
                    style: display(24),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The side labels: the active one is bold with a marker, the other plain, so it is not just colour.
  Widget _label(String text, bool active, TextAlign align) => FloorText(
    '${active ? '● ' : ''}${text.toUpperCase()}',
    size: 14,
    align: align,
    weight: active ? FontWeight.w800 : FontWeight.w500,
    color: active ? Colors.white : Colors.white70,
    letterSpacing: 1.2,
  );
}
