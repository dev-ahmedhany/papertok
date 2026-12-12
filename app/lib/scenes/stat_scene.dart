import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/theme.dart';
import 'core_common.dart';
import 'scene_common.dart';

/// Count-up of the big number. "98.5%" -> prefix "", 98.5, suffix "%".
class StatScene extends SceneBase {
  const StatScene({super.key, required super.scene, required super.accent});

  @override
  Widget build(BuildContext context) {
    final value = scene.str('value');
    final label = scene.str('label');
    final m = RegExp(r'^(\D*?)(\d[\d,]*\.?\d*)(.*)$').firstMatch(value);
    return liveRegion(
      '$value $label',
      Stack(
        children: [
          Glow(color: accent, size: 520),
          SceneBody(
            align: Alignment.center,
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m == null || reduceMotion(context))
                    _big(value)
                  else
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: 0,
                        end: double.parse(m.group(2)!.replaceAll(',', '')),
                      ),
                      duration: const Duration(milliseconds: 1800),
                      curve: Curves.easeOutExpo,
                      builder: (_, v, _) {
                        final decimals = m.group(2)!.contains('.')
                            ? m.group(2)!.split('.').last.length
                            : 0;
                        return _big(
                          '${m.group(1)}${v.toStringAsFixed(decimals)}${m.group(3)}',
                        );
                      },
                    ),
                  const SizedBox(height: 18),
                  Container(
                    width: 64,
                    height: 5,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 18),
                  animateIn(
                    context,
                    FitText(
                      label,
                      maxLines: 4,
                      textAlign: TextAlign.center,
                      style: body(
                        22,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    [FadeEffect(duration: 500.ms)],
                    delay: 600.ms,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _big(String s) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(glueUnits(s), style: display(104, color: accent, height: 1)),
  );
}
