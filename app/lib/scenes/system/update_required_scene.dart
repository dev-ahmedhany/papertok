import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../update/update_action.dart';
import '../core_common.dart';
import '../fit_text.dart';
import '../scene_common.dart';

/// update_required: the server swaps a reel this app is too old to show for [hook, this, outro].
/// A big message and one Update button, through the same code as the force-update gate.
class UpdateRequiredScene extends SceneBase {
  const UpdateRequiredScene({
    super.key,
    required super.scene,
    required super.accent,
    this.open,
    this.platform,
  });

  final Future<void> Function(String url)? open; // tests
  final TargetPlatform? platform; // tests

  @override
  Widget build(BuildContext context) {
    final title = scene.str('title');
    final text = scene.str('text');
    final label = updateLabel(context.l10n);
    return liveRegion(
      '$title. $text',
      Stack(
        children: [
          Glow(color: accent, alignment: const Alignment(0, -0.5)),
          SceneBody(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: accent, width: 2),
                    ),
                    child: Icon(
                      Icons.system_update_rounded,
                      size: 52,
                      color: accent,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ExcludeSemantics(
                  child: FitText(title, maxLines: 4, style: display(36)),
                ),
                const SizedBox(height: 14),
                ExcludeSemantics(
                  child: FitText(
                    text,
                    maxLines: 6,
                    style: body(
                      20,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Tooltip(
                  message: label,
                  child: FilledButton.icon(
                    onPressed: () =>
                        updateApp(defaultStoreUrl(platform), open: open),
                    icon: Icon(
                      kIsWeb
                          ? Icons.refresh_rounded
                          : Icons.open_in_new_rounded,
                    ),
                    label: Text(label),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
