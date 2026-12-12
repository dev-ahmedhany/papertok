import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../api/models.dart';

/// Every scene widget takes the same inputs.
abstract class SceneBase extends StatelessWidget {
  const SceneBase({super.key, required this.scene, required this.accent});
  final Scene scene;
  final Color accent;
}

bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// Applies [effects] — or, when the user asked for less motion, just a quick fade.
Widget animateIn(
  BuildContext context,
  Widget child,
  List<Effect<dynamic>> effects, {
  Duration delay = Duration.zero,
}) {
  if (reduceMotion(context)) {
    return child.animate().fadeIn(duration: 250.ms, delay: delay);
  }
  return child.animate(delay: delay, effects: effects);
}

/// Accessibility wrapper: announces the scene text when it appears.
Widget liveRegion(String label, Widget child) =>
    Semantics(liveRegion: true, label: label, child: child);

/// Soft glow blob behind a scene, in the reel's accent colour.
class Glow extends StatelessWidget {
  const Glow({
    super.key,
    required this.color,
    this.size = 420,
    this.alignment = Alignment.center,
  });
  final Color color;
  final double size;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
          ),
        ),
      ),
    ),
  );
}

/// Standard padding + alignment for scene content. If the content is taller than the
/// space left between the header and footer (small phones), it scales down instead of overflowing.
class SceneBody extends StatelessWidget {
  const SceneBody({
    super.key,
    required this.child,
    this.align = Alignment.centerLeft,
  });
  final Widget child;
  final Alignment align;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final narrow =
        size.width < 330; // small phone / browser zoom: use the room better
    final short = size.height < 600;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        narrow ? 14 : 28,
        short ? 72 : 100,
        narrow ? 14 : 28,
        short ? 120 : 150,
      ),
      child: LayoutBuilder(
        // Align fills the free space, so the content is centred vertically (not stuck at the top).
        builder: (context, c) {
          // Far too small to shrink the scene to fit (it would be unreadable): keep the real text
          // size and let the content scroll / be clipped instead.
          if (c.maxWidth < 200 || c.maxHeight < 150) {
            return ClipRect(
              child: SingleChildScrollView(
                child: SizedBox(width: c.maxWidth, child: child),
              ),
            );
          }
          return Align(
            alignment: align,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: align,
              child: SizedBox(width: c.maxWidth, child: child),
            ),
          );
        },
      ),
    );
  }
}
