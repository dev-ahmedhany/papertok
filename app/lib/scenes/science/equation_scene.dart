import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// 1-3 lines of Unicode maths, big, with a small legend of what each symbol means.
class EquationScene extends SceneBase {
  const EquationScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final lines = strs(scene, 'lines');
    final terms = objs(scene, 'terms');
    final summary =
        '${lines.join('; ')}${terms.isEmpty ? '' : '. ${terms.map((t) => '${t['symbol']} is ${t['meaning']}').join('; ')}'}';
    return ScienceFrame(
      scene: scene,
      accent: accent,
      summary: summary,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: accent.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < lines.length; i++)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                    child: animateIn(
                      context,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          lines[i],
                          textAlign: TextAlign.center,
                          style: display(
                            i == 0 ? 40 : 32,
                            color: i == 0 ? Colors.white : accent,
                          ),
                        ),
                      ),
                      [
                        FadeEffect(duration: 450.ms),
                        SlideEffect(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                          duration: 500.ms,
                          curve: Curves.easeOutCubic,
                        ),
                      ],
                      delay: (250 * i).ms,
                    ),
                  ),
              ],
            ),
          ),
          if (terms.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < terms.length; i++)
                  animateIn(
                    context,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${terms[i]['symbol']}',
                              style: display(20, color: accent),
                            ),
                            TextSpan(
                              text: '  ${terms[i]['meaning']}',
                              style: body(
                                15,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    [FadeEffect(duration: 350.ms)],
                    delay: (700 + 150 * i).ms,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
