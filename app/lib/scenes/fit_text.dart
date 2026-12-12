import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The ONE text rule for every scene label and heading:
///   1. a word is never broken in the middle;
///   2. if the longest word is wider than the box, the font shrinks (never below [minSize], 12);
///   3. then the text wraps at word boundaries, up to [maxLines];
///   4. what still does not fit is cut with "…".
/// Units such as "km/s" or "9 min" are glued with U+2060 / no-break space so they stay together.
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
    required this.style,
    this.maxLines = 2,
    this.textAlign,
    this.minSize = 12,
    this.glue = true,
  });
  final String text;
  final TextStyle style;
  final int maxLines;
  final TextAlign? textAlign;

  /// Never below 12 px (the app's floor for readable text).
  final double minSize;

  /// Join numbers to their units and "a/b" units with no-break characters.
  final bool glue;

  @override
  Widget build(BuildContext context) {
    final shown = glue ? glueUnits(text) : text;
    return LayoutBuilder(
      builder: (context, c) {
        final size = fitFontSize(context, [shown], style, c.maxWidth, minSize);
        final fits = size != null;
        return Text(
          shown,
          style: style.copyWith(fontSize: size ?? minSize),
          maxLines: fits ? maxLines : 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          semanticsLabel: text,
        );
      },
    );
  }
}

/// The largest font size (not below [minSize]) at which the longest word of every text in [texts]
/// fits [width]; null when even [minSize] is too big (the caller should then ellipsize).
/// The longest word is measured with a [TextPainter] at the real text scale.
double? fitFontSize(
  BuildContext context,
  List<String> texts,
  TextStyle style,
  double width,
  double minSize,
) {
  // Measure with the same style Text will really use (DefaultTextStyle merged in).
  style = DefaultTextStyle.of(context).style.merge(style);
  var size = math.max(style.fontSize ?? 14, minSize);
  if (!width.isFinite) return size;
  final scaler = MediaQuery.textScalerOf(context);
  final words = [for (final t in texts) ...t.split(RegExp(r'[ \t\n]+'))];
  var widest = 0.0;
  String longest = '';
  // Measure the widest word at the starting size, then scale down proportionally and re-check.
  for (final w in words) {
    if (w.length > longest.length) longest = w;
  }
  if (longest.isEmpty) return size;
  while (true) {
    final tp = TextPainter(
      text: TextSpan(
        text: longest,
        style: style.copyWith(fontSize: size),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    widest = tp.width;
    if (widest <= width) return size;
    if (size <= minSize) return null;
    size = math.max(minSize, size - 0.5);
  }
}

/// A plain wrapped text that is cut with "…" after [lines].
Widget clip(String text, TextStyle style, int lines, {TextAlign? align}) =>
    Text(
      text,
      style: style,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
    );

/// No line break inside a unit such as "km/s", between a number and its unit, or inside
/// "9 min": U+2060 around the slash, no-break space after a number.
String glueUnits(String s) => s
    .replaceAllMapped(RegExp(r'(\d) (?=[A-Za-zµ°%])'), (m) => '${m[1]} ')
    .replaceAllMapped(
      RegExp(r'([A-Za-zµ°²³]+)/([A-Za-zµ°²³]+)'),
      (m) => '${m[1]}⁠/⁠${m[2]}',
    );
