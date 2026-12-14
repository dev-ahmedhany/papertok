import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Big quote-style text.
class WhyScene extends SceneBase {
  const WhyScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final text = scene.str('text');
    final l = context.l10n;
    return liveRegion(
      l.coreWhySummary(text),
      Stack(
        children: [
          Glow(color: accent, alignment: const Alignment(0, -0.2), size: 560),
          SceneBody(
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  animateIn(
                    context,
                    Text(
                      l.coreOpenQuote,
                      style: display(120, color: accent, height: 0.8),
                    ),
                    [
                      FadeEffect(duration: 400.ms),
                      ScaleEffect(
                        begin: const Offset(0.5, 0.5),
                        end: const Offset(1, 1),
                        curve: Curves.easeOutBack,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  animateIn(
                    context,
                    FitText(
                      l.coreWhyKicker.toUpperCase(),
                      maxLines: 1,
                      style: body(
                        14,
                        color: readableAccent(accent),
                        weight: FontWeight.w800,
                      ).copyWith(letterSpacing: 3),
                    ),
                    [FadeEffect(duration: 400.ms)],
                    delay: 250.ms,
                  ),
                  const SizedBox(height: 14),
                  animateIn(
                    context,
                    FitText(
                      text,
                      maxLines: 8,
                      style: display(36, weight: FontWeight.w600, height: 1.2),
                    ),
                    [
                      FadeEffect(duration: 700.ms),
                      SlideEffect(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                        duration: 700.ms,
                        curve: Curves.easeOut,
                      ),
                    ],
                    delay: 450.ms,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
