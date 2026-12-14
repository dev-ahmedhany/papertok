import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Two cards sliding in from opposite sides, with ✗ / ✓ icons (never colour alone).
class CompareScene extends SceneBase {
  const CompareScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // The labels come with the reel; "Before" / "After" only when it has none.
    final bl = scene.str('before_label').isEmpty
        ? l.coreBefore
        : scene.str('before_label');
    final al = scene.str('after_label').isEmpty
        ? l.coreAfter
        : scene.str('after_label');
    final b = scene.str('before'), a = scene.str('after');
    // The cards slide in from opposite sides, mirrored in a right-to-left language.
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return liveRegion(
      l.coreCompareSummary(bl, b, al, a),
      Stack(
        children: [
          Glow(color: accent, alignment: const AlignmentDirectional(0.7, 0.5)),
          SceneBody(
            align: Alignment.center,
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  animateIn(
                    context,
                    _card(
                      bl,
                      b,
                      Icons.close_rounded,
                      Colors.white.withValues(alpha: 0.75),
                      Colors.white.withValues(alpha: 0.06),
                      false,
                    ),
                    [
                      FadeEffect(duration: 400.ms),
                      SlideEffect(
                        begin: Offset(-1.2 * dir, 0),
                        end: Offset.zero,
                        duration: 600.ms,
                        curve: Curves.easeOutCubic,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  animateIn(
                    context,
                    Icon(Icons.arrow_downward_rounded, color: accent, size: 36),
                    [FadeEffect(duration: 300.ms)],
                    delay: 700.ms,
                  ),
                  const SizedBox(height: 16),
                  animateIn(
                    context,
                    _card(
                      al,
                      a,
                      Icons.check_rounded,
                      readableAccent(accent),
                      accent.withValues(alpha: 0.16),
                      true,
                    ),
                    [
                      FadeEffect(duration: 400.ms),
                      SlideEffect(
                        begin: Offset(1.2 * dir, 0),
                        end: Offset.zero,
                        duration: 600.ms,
                        curve: Curves.easeOutCubic,
                      ),
                    ],
                    delay: 900.ms,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
    String label,
    String text,
    IconData icon,
    Color iconColor,
    Color bg,
    bool strong,
  ) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: strong ? accent : Colors.white24,
        width: strong ? 2 : 1,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: iconColor, width: 2),
          ),
          child: Icon(icon, color: iconColor, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(
                label.toUpperCase(),
                maxLines: 1,
                style: body(
                  13,
                  color: iconColor,
                  weight: FontWeight.w800,
                ).copyWith(letterSpacing: 2),
              ),
              const SizedBox(height: 6),
              FitText(
                text,
                maxLines: 6,
                style: display(
                  24,
                  weight: strong ? FontWeight.w700 : FontWeight.w500,
                  color: strong
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.8),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
