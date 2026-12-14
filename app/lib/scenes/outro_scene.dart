import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Closing card; the button pulses. Tapping it is handled by the player's footer buttons,
/// so this widget only shows the call to action.
class OutroScene extends SceneBase {
  const OutroScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final text = scene.str('text');
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: FitText(
              text,
              maxLines: 4,
              textAlign: TextAlign.center,
              style: display(26, color: Colors.black),
            ),
          ),
          const SizedBox(width: 10),
          // ↗ points along the reading direction (mirrored in Arabic).
          Transform.flip(
            flipX: Directionality.of(context) == TextDirection.rtl,
            child: const Icon(
              Icons.arrow_outward_rounded,
              color: Colors.black,
              size: 28,
            ),
          ),
        ],
      ),
    );
    return liveRegion(
      text,
      Stack(
        children: [
          Glow(color: accent, size: 600),
          SceneBody(
            align: Alignment.center,
            child: ExcludeSemantics(
              child: reduceMotion(context)
                  ? pill
                  : pill
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scale(
                          begin: const Offset(1, 1),
                          end: const Offset(1.08, 1.08),
                          duration: 900.ms,
                          curve: Curves.easeInOut,
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
