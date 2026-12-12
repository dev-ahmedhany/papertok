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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                    child: animateIn(
                      context,
                      _EquationLine(
                        lines[i],
                        display(
                          i == 0 ? 40 : 32,
                          color: i == 0 ? Colors.white : accent,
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
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < terms.length; i++)
                  animateIn(
                    context,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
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
                                13,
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

/// One line of maths: kept on ONE line when it fits at 20 px or more (an equation is easier to read
/// unbroken); otherwise it follows the shared text rule (FitText: no split words, wrap, ellipsis).
class _EquationLine extends StatelessWidget {
  const _EquationLine(this.text, this.style);
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final scaler = MediaQuery.textScalerOf(context);
      for (var size = style.fontSize!; size >= 20; size -= 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: style.copyWith(fontSize: size),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        if (tp.width <= c.maxWidth) {
          return Text(
            text,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: style.copyWith(fontSize: size),
          );
        }
      }
      return FitText(
        text,
        maxLines: 3,
        textAlign: TextAlign.center,
        style: style,
      );
    },
  );
}
