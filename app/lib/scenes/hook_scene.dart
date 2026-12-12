import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Word-by-word kinetic text.
class HookScene extends SceneBase {
  const HookScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final text = scene.str('text');
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return liveRegion(
      text,
      Stack(
        children: [
          Glow(color: accent, alignment: const Alignment(0.6, -0.5)),
          SceneBody(
            child: ExcludeSemantics(
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < words.length; i++)
                    animateIn(
                      context,
                      FitText(
                        words[i],
                        maxLines: 1,
                        style: display(
                          46,
                          color: i % 5 == 3 ? accent : Colors.white,
                        ),
                      ),
                      [
                        FadeEffect(duration: 350.ms, curve: Curves.easeOut),
                        SlideEffect(
                          begin: const Offset(0, 0.6),
                          end: Offset.zero,
                          duration: 450.ms,
                          curve: Curves.easeOutBack,
                        ),
                        ScaleEffect(
                          begin: const Offset(0.85, 0.85),
                          end: const Offset(1, 1),
                          duration: 450.ms,
                        ),
                      ],
                      delay: (130 * i).ms,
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
