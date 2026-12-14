import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Accent colours a reel can ask for (SPEC §4). Unknown names fall back to violet.
const Map<String, Color> accentColors = {
  'violet': Color(0xFF8B5CF6),
  'teal': Color(0xFF14B8A6),
  'amber': Color(0xFFF59E0B),
  'rose': Color(0xFFF43F5E),
  'sky': Color(0xFF0EA5E9),
  'lime': Color(0xFF84CC16),
};

Color accentFor(String name) => accentColors[name] ?? accentColors['violet']!;

const Color inkBlack = Color(0xFF0A0A0F);
const Color inkSoft = Color(0xFF16161F);

/// Material icon names allowed by SPEC §4 -> icon data.
const Map<String, IconData> reelIcons = {
  'psychology': Icons.psychology,
  'system_update': Icons.system_update_rounded,
  'memory': Icons.memory,
  'bolt': Icons.bolt,
  'speed': Icons.speed,
  'security': Icons.security,
  'lock': Icons.lock,
  'cloud': Icons.cloud,
  'hub': Icons.hub,
  'science': Icons.science,
  'insights': Icons.insights,
  'smart_toy': Icons.smart_toy,
  'visibility': Icons.visibility,
  'translate': Icons.translate,
  'code': Icons.code,
  'bug_report': Icons.bug_report,
  'rocket_launch': Icons.rocket_launch,
  'savings': Icons.savings,
  'eco': Icons.eco,
  'health_and_safety': Icons.health_and_safety,
  'school': Icons.school,
  'groups': Icons.groups,
  'auto_graph': Icons.auto_graph,
  'functions': Icons.functions,
  'image': Icons.image,
  'mic': Icons.mic,
  'videocam': Icons.videocam,
  'public': Icons.public,
  'lightbulb': Icons.lightbulb,
  'warning': Icons.warning,
  'check_circle': Icons.check_circle,
};

IconData iconFor(String name) => reelIcons[name] ?? Icons.auto_awesome;

/// Font families tried after the bundled Latin ones (Space Grotesk, Inter) for the scripts they do
/// not cover: Arabic, Devanagari, Chinese and Japanese. EMPTY in the app, on purpose: Android, iOS
/// and the web engine fall back to their own script fonts by themselves, and nothing here may stand
/// in the way of that. `flutter test` has no platform fallback, so test/flutter_test_config.dart
/// registers real Noto fonts and lists them here: every language is measured and drawn with real
/// glyphs in tests.
List<String> scriptFallbackFonts = const [];

// The script fonts go before google_fonts' own fallback name ("Inter"), which no platform has
// installed: a font manager that answers an unknown name with its default font (the test one
// does) would otherwise draw CJK with that font.
TextStyle _withScriptFallback(TextStyle s) => scriptFallbackFonts.isEmpty
    ? s
    : s.copyWith(
        fontFamilyFallback: [...scriptFallbackFonts, ...?s.fontFamilyFallback],
      );

ThemeData buildTheme() {
  final theme = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: inkBlack,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accentColors['violet']!,
      brightness: Brightness.dark,
      surface: inkBlack,
    ),
  );
  // Material's own text (dialogs, buttons, fields) uses the platform font; see scriptFallbackFonts.
  return scriptFallbackFonts.isEmpty
      ? theme
      : theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamilyFallback: scriptFallbackFonts,
          ),
        );
}

/// Big, confident display type used by every scene.
TextStyle display(
  double size, {
  Color color = Colors.white,
  FontWeight weight = FontWeight.w700,
  double height = 1.1,
}) => _withScriptFallback(
  GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: -size * 0.02,
  ),
);

TextStyle body(
  double size, {
  Color color = Colors.white,
  FontWeight weight = FontWeight.w500,
  double height = 1.35,
}) => _withScriptFallback(
  GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  ),
);
