import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Icon pop + title slide + text fade.
class PointScene extends SceneBase {
  const PointScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final title = scene.str('title');
    final text = scene.str('text');
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return liveRegion(
      context.l10n.coreTitleThenText(title, text),
      Stack(
        children: [
          Glow(
            color: accent,
            alignment: const AlignmentDirectional(-0.7, -0.6),
          ),
          SceneBody(
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  animateIn(
                    context,
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: accent, width: 2),
                      ),
                      child: Icon(
                        iconFor(scene.str('icon')),
                        size: 52,
                        color: accent,
                      ),
                    ),
                    [
                      ScaleEffect(
                        begin: const Offset(0, 0),
                        end: const Offset(1, 1),
                        duration: 600.ms,
                        curve: Curves.elasticOut,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  animateIn(
                    context,
                    FitText(title, maxLines: 4, style: display(40)),
                    [
                      FadeEffect(duration: 400.ms),
                      SlideEffect(
                        begin: Offset(-0.3 * dir, 0),
                        end: Offset.zero,
                        duration: 500.ms,
                        curve: Curves.easeOutCubic,
                      ),
                    ],
                    delay: 350.ms,
                  ),
                  const SizedBox(height: 16),
                  animateIn(
                    context,
                    FitText(
                      text,
                      maxLines: 10,
                      style: body(
                        22,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    [FadeEffect(duration: 600.ms)],
                    delay: 800.ms,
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
