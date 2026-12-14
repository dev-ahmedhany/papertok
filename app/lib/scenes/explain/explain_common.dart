import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';

import '../fit_text.dart';
export '../fit_text.dart';

/// Tolerant readers: a missing or odd field gives an empty list, never an exception.
List<String> strings(Scene s, String key) => s.data[key] is List
    ? [for (final e in s.data[key] as List) '$e']
    : const [];

List<Map<String, dynamic>> objects(Scene s, String key) => s.data[key] is List
    ? [
        for (final e in s.data[key] as List)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

String field(Map<String, dynamic> m, String key) => '${m[key] ?? ''}';

/// The frame every explain scene shares: glow, a small text label ("DEFINITION": the meaning is
/// never colour alone), the content, and ONE screen-reader label made from the caption plus a
/// short summary of the data.
class ExplainFrame extends StatelessWidget {
  const ExplainFrame({
    super.key,
    required this.scene,
    required this.accent,
    required this.kicker,
    required this.child,
    this.summary = '',
    this.align = AlignmentDirectional.centerStart,
  });
  final Scene scene;
  final Color accent;
  final String kicker;
  final String summary;
  final Widget child;

  /// Where the content sits; start/end follow the reading direction (Arabic: right).
  final AlignmentGeometry align;

  @override
  Widget build(BuildContext context) {
    final caption = scene.str('caption');
    final label = [
      kicker,
      caption,
      summary,
    ].where((e) => e.isNotEmpty).join('. ');
    // The scene is shrunk to fit anyway; a huge text scale would only break big words in the
    // middle, so cap it here (the screen reader and the layout still follow the user's setting).
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: _frame(label, Directionality.of(context)),
    );
  }

  Widget _frame(String label, TextDirection dir) {
    return liveRegion(
      label,
      Stack(
        children: [
          Glow(
            color: accent,
            alignment: const AlignmentDirectional(0.7, -0.7).resolve(dir),
          ),
          SceneBody(
            align: align.resolve(dir),
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(kicker, accent: accent),
                  const SizedBox(height: 16),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small uppercase label above the content.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, required this.accent});
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withValues(alpha: 0.7)),
    ),
    child: Text(
      text.toUpperCase(),
      style: body(
        13,
        color: Colors.white,
        weight: FontWeight.w700,
      ).copyWith(letterSpacing: 1.0),
    ),
  );
}

/// A dark rounded panel; [strong] draws an accent border (used to mark the highlighted one,
/// together with a text or icon marker).
Widget panel(
  Widget child, {
  required Color accent,
  bool strong = false,
  EdgeInsets padding = const EdgeInsets.all(16),
}) => Container(
  width: double.infinity,
  padding: padding,
  decoration: BoxDecoration(
    color: inkSoft,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: strong ? accent : Colors.white12,
      width: strong ? 2.5 : 1,
    ),
  ),
  child: child,
);

/// Entrance: fade + slide up, staggered by [index]. Reduced motion: a quick fade.
Widget enter(BuildContext context, Widget child, int index) =>
    animateIn(context, child, [
      FadeEffect(duration: 400.ms),
      SlideEffect(
        begin: const Offset(0, 0.12),
        end: Offset.zero,
        duration: 450.ms,
        curve: Curves.easeOutCubic,
      ),
    ], delay: (250 + index * 220).ms);

/// A round badge with a short text label inside ("1", "Q", "+").
Widget badge(
  String text,
  Color accent, {
  double size = 34,
  bool filled = true,
}) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: filled ? accent : Colors.transparent,
    border: Border.all(color: accent, width: 2),
  ),
  child: Text(
    text,
    style: display(
      math.max(13, size * 0.5),
      color: filled ? Colors.black : Colors.white,
    ),
  ),
);

/// A label or heading on the shared text rule (see FitText): never splits a word, shrinks to the
/// 12 px floor, wraps at word boundaries, then ends with "…". Use inside IntrinsicHeight only
/// through fitFontSize + Text.
Widget fit(String text, TextStyle style, int lines, {TextAlign? align}) =>
    FitText(text, style: style, maxLines: lines, textAlign: align);
