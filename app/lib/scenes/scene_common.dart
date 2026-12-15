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

/// Soft glow blob behind a scene, in the reel's accent colour. An [AlignmentDirectional] mirrors
/// it in a right-to-left language.
class Glow extends StatelessWidget {
  const Glow({
    super.key,
    required this.color,
    this.size = 420,
    this.alignment = Alignment.center,
  });
  final Color color;
  final double size;
  final AlignmentGeometry alignment;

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
/// The default sits at the reading start: the left, or the right in Arabic.
class SceneBody extends StatelessWidget {
  const SceneBody({
    super.key,
    required this.child,
    this.align = AlignmentDirectional.centerStart,
  });
  final Widget child;
  final AlignmentGeometry align;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final narrow =
        size.width < 330; // small phone / browser zoom: use the room better
    final short = size.height < 600;
    // Scene type is already display-sized: past x1.5 it would be shrunk to unreadable by the
    // fit-to-box below (and words would break). The full text is always in the Semantics label.
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: narrow ? 1.3 : 1.5);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: _padded(narrow, short),
    );
  }

  Widget _padded(bool narrow, bool short) {
    return Padding(
      // Nothing sits over the top of a reel any more (TikTok layout); the caption, the action
      // column and the progress line take the bottom.
      padding: EdgeInsets.fromLTRB(
        narrow ? 14 : 28,
        short ? 16 : 24,
        narrow ? 14 : 28,
        short ? 200 : 235,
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
          return _FitToBox(
            width: c.maxWidth,
            height: c.maxHeight,
            align: align,
            child: child,
          );
        },
      ),
    );
  }
}

/// Lays [child] out, and if it is taller than [height] makes the layout wider (width / scale) and
/// scales it down, so the text fills the width instead of becoming a narrow, tiny column.
/// The scale never goes below [_minScale]; beyond that the usual scale-down applies.
class _FitToBox extends StatefulWidget {
  const _FitToBox({
    required this.width,
    required this.height,
    required this.align,
    required this.child,
  });
  final double width, height;
  final AlignmentGeometry align;
  final Widget child;

  @override
  State<_FitToBox> createState() => _FitToBoxState();
}

class _FitToBoxState extends State<_FitToBox> {
  static const _minScale = 0.62;
  final _key = GlobalKey();
  double _scale = 1;
  int _tries = 0;

  @override
  void didUpdateWidget(_FitToBox old) {
    super.didUpdateWidget(old);
    if (old.width != widget.width || old.height != widget.height) {
      _scale = 1;
      _tries = 0;
    }
  }

  void _measure() {
    if (!mounted) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    // the fit that FittedBox would apply right now
    final fit = (widget.height / box.size.height).clamp(0.0, 1.0);
    final wanted = fit.clamp(_minScale, 1.0);
    if (wanted < _scale - 0.02 && _tries < 4) {
      _tries++;
      setState(() => _scale = wanted);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return Align(
      alignment: widget.align,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: widget.align,
        child: SizedBox(
          key: _key,
          width: widget.width / _scale,
          child: widget.child,
        ),
      ),
    );
  }
}
