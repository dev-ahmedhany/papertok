import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Items appear one by one along a vertical line.
class StepsScene extends SceneBase {
  const StepsScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final title = scene.str('title');
    final items = scene.items;
    final l = context.l10n;
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return liveRegion(
      l.coreLabelled(title, items.join(l.coreListSeparator)),
      Stack(
        children: [
          Glow(color: accent, alignment: const AlignmentDirectional(-0.6, 0.6)),
          SceneBody(
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, box) {
                  // Item font size is shared by all rows: the longest word of any item must fit
                  // (no IntrinsicHeight-safe FitText here, so measure once and use plain Text).
                  final itemStyle = display(28, weight: FontWeight.w600);
                  final itemSize =
                      fitFontSize(
                        context,
                        items,
                        itemStyle,
                        box.maxWidth - 62,
                        12,
                      ) ??
                      12;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      animateIn(
                        context,
                        FitText(title, maxLines: 3, style: display(36)),
                        [
                          FadeEffect(duration: 400.ms),
                          SlideEffect(
                            begin: const Offset(0, 0.4),
                            end: Offset.zero,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      for (var i = 0; i < items.length; i++)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 48,
                                child: Column(
                                  children: [
                                    animateIn(
                                      context,
                                      Container(
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: accent,
                                        ),
                                        child: Text(
                                          '${i + 1}',
                                          style: display(
                                            22,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                      [
                                        ScaleEffect(
                                          begin: const Offset(0, 0),
                                          end: const Offset(1, 1),
                                          duration: 450.ms,
                                          curve: Curves.easeOutBack,
                                        ),
                                      ],
                                      delay: (500 + 700 * i).ms,
                                    ),
                                    if (i < items.length - 1)
                                      Expanded(
                                        child: animateIn(
                                          context,
                                          Container(
                                            width: 3,
                                            color: accent.withValues(
                                              alpha: 0.5,
                                            ),
                                          ),
                                          [
                                            ScaleEffect(
                                              begin: const Offset(1, 0),
                                              end: const Offset(1, 1),
                                              alignment: Alignment.topCenter,
                                              duration: 500.ms,
                                            ),
                                          ],
                                          delay: (800 + 700 * i).ms,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 6,
                                    bottom: 26,
                                  ),
                                  child: animateIn(
                                    context,
                                    Container(
                                      constraints: const BoxConstraints(
                                        minHeight: 44,
                                      ),
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        glueUnits(items[i]),
                                        maxLines: 4,
                                        overflow: TextOverflow.ellipsis,
                                        style: itemStyle.copyWith(
                                          fontSize: itemSize,
                                        ),
                                      ),
                                    ),
                                    [
                                      FadeEffect(duration: 400.ms),
                                      SlideEffect(
                                        begin: Offset(0.2 * dir, 0),
                                        end: Offset.zero,
                                        duration: 450.ms,
                                      ),
                                    ],
                                    delay: (600 + 700 * i).ms,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
