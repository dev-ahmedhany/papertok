import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../scene_common.dart';

/// Shared pieces of the meta family: colour roles that never rely on hue alone, a frame
/// (glow + caption + Semantics), and small helpers for the scene JSON.

/// A list of objects from the scene JSON ([] when missing).
List<Map<String, dynamic>> metaObjs(Scene s, String key) => s.data[key] is List
    ? [
        for (final e in s.data[key] as List)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

/// A list of strings from the scene JSON ([] when missing).
List<String> metaStrs(Scene s, String key) => s.data[key] is List
    ? [for (final e in s.data[key] as List) '$e']
    : const [];

double metaNum(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

/// Colour for a role. The mark from [metaRoleMark] always goes with it.
Color metaRoleColor(String role, Color accent) => switch (role) {
  'positive' => accentColors['lime']!,
  'negative' => accentColors['rose']!,
  'neutral' => Colors.white.withValues(alpha: 0.85),
  'muted' => Colors.white.withValues(alpha: 0.6),
  _ => accent,
};

/// ▲ positive, ▼ negative, ◆ neutral, ■ muted, ● accent: a shape for every role.
String metaRoleMark(String role) => switch (role) {
  'positive' => '▲',
  'negative' => '▼',
  'neutral' => '◆',
  'muted' => '■',
  _ => '●',
};

/// The scene frame: glow, the scene body, and the caption (spoken and read by screen readers).
class MetaFrame extends StatelessWidget {
  const MetaFrame({
    super.key,
    required this.scene,
    required this.accent,
    required this.child,
    this.interactive = false,
    this.summary = '',
  });

  final Scene scene;
  final Color accent;
  final Widget child;

  /// True when the body holds links or buttons, so its semantics stay visible.
  final bool interactive;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final caption = scene.str('caption');
    final content = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: child,
            ),
          ),
          const SizedBox(height: 18),
          animateIn(
            context,
            Text(
              caption,
              textAlign: TextAlign.center,
              style: body(
                19,
                color: Colors.white.withValues(alpha: 0.88),
                weight: FontWeight.w500,
              ),
            ),
            [FadeEffect(duration: 500.ms)],
            delay: 500.ms,
          ),
        ],
      ),
    );
    return liveRegion(
      summary.isEmpty ? caption : '$caption. $summary',
      Stack(
        children: [
          Glow(color: accent, size: 520, alignment: const Alignment(0, -0.2)),
          SceneBody(
            align: Alignment.center,
            child: interactive ? content : ExcludeSemantics(child: content),
          ),
        ],
      ),
    );
  }
}

/// A lighter tint of the accent for small text on the dark background (>= 4.5:1).
Color metaTextAccent(Color accent) =>
    Color.lerp(accent, Colors.white, 0.35) ?? accent;

/// A rounded card with an accent border (the look every meta scene shares).
class MetaCard extends StatelessWidget {
  const MetaCard({
    super.key,
    required this.accent,
    required this.child,
    this.borderColor,
  });

  final Color accent;
  final Color? borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: borderColor ?? accent.withValues(alpha: 0.8),
        width: 2,
      ),
    ),
    child: child,
  );
}
