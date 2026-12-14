import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// {"type":"quote","text","by","ms"}: a real sentence from the abstract, big, with "— by".
class QuoteScene extends SceneBase {
  const QuoteScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final text = scene.str('text');
    final by = scene.str('by');
    final l = context.l10n;
    return liveRegion(
      by.isEmpty ? l.coreQuoteSummary(text) : l.coreQuoteSummaryBy(text, by),
      Stack(
        children: [
          Glow(
            color: accent,
            alignment: const AlignmentDirectional(0.5, -0.3),
            size: 520,
          ),
          SceneBody(
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  animateIn(
                    context,
                    Icon(Icons.format_quote_rounded, size: 72, color: accent),
                    [
                      FadeEffect(duration: 400.ms),
                      ScaleEffect(
                        begin: const Offset(0.4, 0.4),
                        end: const Offset(1, 1),
                        duration: 500.ms,
                        curve: Curves.easeOutBack,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  animateIn(
                    context,
                    FitText(
                      text,
                      maxLines: 10,
                      style: display(32, weight: FontWeight.w600, height: 1.25),
                    ),
                    [
                      FadeEffect(duration: 700.ms),
                      SlideEffect(
                        begin: const Offset(0, 0.12),
                        end: Offset.zero,
                        duration: 700.ms,
                        curve: Curves.easeOut,
                      ),
                    ],
                    delay: 350.ms,
                  ),
                  if (by.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    animateIn(
                      context,
                      Row(
                        children: [
                          Container(width: 32, height: 3, color: accent),
                          const SizedBox(width: 10),
                          Flexible(
                            child: FitText(
                              by, // the rule before it is the dash
                              maxLines: 2,
                              style: body(
                                18,
                                color: readableAccent(accent),
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      [FadeEffect(duration: 500.ms)],
                      delay: 1100.ms,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
