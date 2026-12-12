import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';

/// Base class of the interactive story scenes: they keep a little state (revealed? picked?).
abstract class StoryScene extends StatefulWidget {
  const StoryScene({super.key, required this.scene, required this.accent});
  final Scene scene;
  final Color accent;
}

/// When an untouched scene reveals itself: when the voice line ends (the pre-generated audio length,
/// if the scene has one), but never later than 60% of the scene, so the answer is on screen before
/// the player moves on. Auto-advance is never blocked by a scene.
Duration autoRevealDelay(Scene scene) {
  var ms = (scene.ms * 0.6).round();
  final audio = scene.audioMs;
  if (audio != null && audio > 0 && audio + 300 < ms) ms = audio + 300;
  return Duration(milliseconds: ms.clamp(1200, 4500));
}

/// "Tap to reveal, or it reveals itself": one boolean [revealed] plus the timer behind it.
/// With reduced motion the scene starts in its final (revealed) state.
mixin Reveals<T extends StoryScene> on State<T> {
  bool revealed = false;
  Timer? _revealTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      revealed = true;
    } else {
      _revealTimer = Timer(autoRevealDelay(widget.scene), reveal);
    }
  }

  void reveal() {
    _revealTimer?.cancel();
    if (mounted && !revealed) setState(() => revealed = true);
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    super.dispose();
  }
}

/// "Lines that appear one after another": [shown] of [total]; taps and a timer add more.
mixin Sequence<T extends StoryScene> on State<T> {
  int shown = 1;
  Timer? _seqTimer;
  bool _seqStarted = false;
  int get total;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seqStarted) return;
    _seqStarted = true;
    if (reduceMotion(context)) {
      shown = total;
      return;
    }
    final every = Duration(
      milliseconds: (autoRevealDelay(widget.scene).inMilliseconds / total)
          .round()
          .clamp(700, 2500),
    );
    _seqTimer = Timer.periodic(every, (_) => next());
  }

  void next() {
    if (!mounted) return;
    if (shown >= total) {
      _seqTimer?.cancel();
    } else {
      setState(() => shown++);
    }
  }

  void showAll() {
    _seqTimer?.cancel();
    if (mounted) setState(() => shown = total);
  }

  @override
  void dispose() {
    _seqTimer?.cancel();
    super.dispose();
  }
}

/// A colour ROLE from the catalog -> a theme colour. Never the only carrier of meaning:
/// every use is paired with an icon, a sign or a word.
Color roleColor(String role, Color accent) {
  switch (role) {
    case 'positive':
      return accentColors['teal']!;
    case 'negative':
      return accentColors['rose']!;
    case 'muted':
      return Colors.white38;
    case 'neutral':
      return Colors.white70;
    default:
      return accent;
  }
}

/// Text list helper: a JSON list of strings (tolerant).
List<String> stringList(Scene s, String key) => s.data[key] is List
    ? [for (final e in s.data[key] as List) '$e']
    : const <String>[];

/// A JSON list of objects (tolerant).
List<Map<String, dynamic>> objectList(Scene s, String key) =>
    s.data[key] is List
    ? [
        for (final e in s.data[key] as List)
          if (e is Map<String, dynamic>) e,
      ]
    : const [];

/// "98.5" / "40" for a number from the JSON.
String fmtNumber(num n) {
  if (n == n.roundToDouble()) return n.round().toString();
  return n.toStringAsFixed(1);
}

num numberOf(Scene s, String key, [num fallback = 0]) {
  final v = s.data[key];
  return v is num ? v : (num.tryParse('$v') ?? fallback);
}

/// The little label pill at the top of every story scene.
class StoryTag extends StatelessWidget {
  const StoryTag({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
  });
  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withValues(alpha: 0.6)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label.toUpperCase(),
            style: body(
              13,
              weight: FontWeight.w800,
              color: accent,
            ).copyWith(letterSpacing: 1.4),
          ),
        ),
      ],
    ),
  );
}

/// The shared frame: glow, tag, content, a "tap" hint, and the caption as the screen-reader label.
class StoryFrame extends StatelessWidget {
  const StoryFrame({
    super.key,
    required this.accent,
    required this.caption,
    required this.tagIcon,
    required this.tagLabel,
    required this.child,
    this.hint,
    this.showHint = true,
    this.align = Alignment.centerLeft,
  });
  final Color accent;
  final String caption;
  final IconData tagIcon;
  final String tagLabel;
  final Widget child;
  final String? hint;
  final bool showHint;
  final Alignment align;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: caption,
    child: Stack(
      children: [
        Glow(color: accent, alignment: const Alignment(0.6, -0.5)),
        SceneBody(
          align: align,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: StoryTag(icon: tagIcon, label: tagLabel, accent: accent),
              ),
              const SizedBox(height: 18),
              child,
              if (hint != null) ...[
                const SizedBox(height: 14),
                ExcludeSemantics(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: showHint ? 0.6 : 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.touch_app,
                          size: 16,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            hint!,
                            style: body(14, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

enum TileState { idle, picked, correct, wrong, dim }

/// One answer option: letter, text and a shape marker (tick / cross), so colour is never the only signal.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.text,
    required this.letter,
    required this.accent,
    this.state = TileState.idle,
    this.onTap,
  });
  final String text, letter;
  final Color accent;
  final TileState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final good = roleColor('positive', accent);
    final bad = roleColor('negative', accent);
    final (Color edge, IconData? mark, String word) = switch (state) {
      TileState.correct => (good, Icons.check_circle, 'correct'),
      TileState.wrong => (bad, Icons.cancel, 'wrong'),
      TileState.picked => (accent, Icons.radio_button_checked, 'your pick'),
      _ => (Colors.white24, null, ''),
    };
    final dim = state == TileState.dim;
    return Semantics(
      button: onTap != null,
      label: '$letter. $text${word.isEmpty ? '' : ', $word'}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: edge.withValues(
              alpha: state == TileState.idle || dim ? 0.06 : 0.2,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: edge,
              width: state == TileState.idle || dim ? 1.5 : 3,
            ),
          ),
          child: Opacity(
            opacity: dim ? 0.5 : 1,
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54),
                  ),
                  child: Text(letter, style: body(14, weight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text, style: body(18, weight: FontWeight.w600)),
                ),
                if (mark != null) ...[
                  const SizedBox(width: 8),
                  Icon(mark, color: edge, size: 26),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A verdict line: icon + words (+ colour). Fades in when [visible].
class VerdictLine extends StatelessWidget {
  const VerdictLine({
    super.key,
    required this.visible,
    required this.icon,
    required this.title,
    required this.color,
    this.detail = '',
  });
  final bool visible;
  final IconData icon;
  final String title, detail;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: const Duration(milliseconds: 400),
    opacity: visible ? 1 : 0,
    child: ExcludeSemantics(
      excluding: !visible,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Flexible(
                child: Text(title, style: display(22, color: color)),
              ),
            ],
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              detail,
              style: body(17, color: Colors.white.withValues(alpha: 0.85)),
            ),
          ],
        ],
      ),
    ),
  );
}

const letters = ['A', 'B', 'C', 'D'];

/// Emoji font fallbacks (the sheet tool registers NotoColorEmoji; phones and browsers have their own).
const emojiFonts = [
  'Apple Color Emoji',
  'Segoe UI Emoji',
  'Noto Color Emoji',
  'NotoColorEmoji',
];
