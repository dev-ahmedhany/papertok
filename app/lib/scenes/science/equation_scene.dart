import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// The app fonts have no nabla (it drew as a "?" box): show it as the word "grad", which maths
/// readers know. Screen readers still get the original text (see the summary below).
/// Space Grotesk / Inter lack some Greek and maths letters (η λ Σ drew as "?" boxes): fall back to
/// fonts that have them.
const _mathFallback = ['Roboto', 'NotoSansMath', 'NotoSans'];

String _safe(String s) => s.replaceAll(RegExp('∇ ?'), 'grad ');

/// 1-3 lines of Unicode maths, big, with a small legend of what each symbol means.
class EquationScene extends SceneBase {
  const EquationScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final lines = strs(scene, 'lines');
    final terms = objs(scene, 'terms');
    final l = context.l10n;
    final summary =
        '${lines.join('; ')}${terms.isEmpty ? '' : '. ${terms.map((t) => l.sciEquationTerm('${t['symbol']}', '${t['meaning']}')).join('; ')}'}';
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
                        _safe(lines[i]),
                        display(
                          i == 0 ? 40 : 32,
                          color: i == 0 ? Colors.white : accent,
                        ).copyWith(fontFamilyFallback: _mathFallback),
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
                              text: _safe('${terms[i]['symbol']}'),
                              style: display(
                                20,
                                color: accent,
                              ).copyWith(fontFamilyFallback: _mathFallback),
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
/// Maths reads left to right in every language (a leading minus stays in front in Arabic too).
class _EquationLine extends StatelessWidget {
  const _EquationLine(this.text, this.style);
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: _line());

  Widget _line() => LayoutBuilder(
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
