import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';
import 'science_common.dart';

/// "5 km  =  about 3 miles": the paper's value, an equals sign and what it means in everyday units.
class UnitConvertScene extends SceneBase {
  const UnitConvertScene({
    super.key,
    required super.scene,
    required super.accent,
  });

  /// Spoken text has no joiners.
  static String plain(String s) =>
      s.replaceAll('\u2060', '').replaceAll('\u00A0', ' ');

  @override
  Widget build(BuildContext context) {
    final from = glueUnits(
      '${fmtNum(scene.data['from_value'])} ${scene.str('from_unit')}',
    );
    var to = glueUnits(scene.str('to_text'));
    // "a virus is about 100" ends on a bare number: the number is in the same unit as the left side
    final unit = scene.str('from_unit');
    if (unit.isNotEmpty && RegExp(r'\d\s*$').hasMatch(to)) {
      to = '${to.trimRight()} $unit';
    }
    final note = glueUnits(scene.str('note'));
    return ScienceFrame(
      scene: scene,
      accent: accent,
      summary: plain(
        '${context.l10n.sciUnitEquals(from, to)}${note.isEmpty ? '' : '. $note'}',
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          animateIn(
            context,
            FitText(
              from,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: display(54, color: Colors.white),
            ),
            [
              FadeEffect(duration: 450.ms),
              ScaleEffect(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1, 1),
                duration: 500.ms,
              ),
            ],
          ),
          const SizedBox(height: 6),
          animateIn(context, Text('=', style: display(44, color: accent)), [
            FadeEffect(duration: 300.ms),
          ], delay: 400.ms),
          const SizedBox(height: 6),
          animateIn(
            context,
            FitText(
              to,
              maxLines: 4,
              textAlign: TextAlign.center,
              style: display(40, color: accent),
            ),
            [
              FadeEffect(duration: 450.ms),
              SlideEffect(
                begin: const Offset(0, 0.2),
                end: Offset.zero,
                duration: 500.ms,
              ),
            ],
            delay: 650.ms,
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 14),
            animateIn(
              context,
              FitText(
                scene.str('note'),
                maxLines: 4,
                textAlign: TextAlign.center,
                style: body(16, color: Colors.white.withValues(alpha: 0.75)),
              ),
              [FadeEffect(duration: 400.ms)],
              delay: 1000.ms,
            ),
          ],
        ],
      ),
    );
  }
}
