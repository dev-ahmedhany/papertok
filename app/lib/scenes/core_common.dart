import 'package:material_ui/material_ui.dart';

export 'fit_text.dart';

/// The accent, lightened until small text in it reads at 4.5:1 or better on the dark scene
/// background (violet accents were ~3.5:1).
Color readableAccent(Color accent, {Color on = const Color(0xFF0B0B10)}) {
  var c = accent;
  for (var i = 0; i < 10 && _ratio(c, on) < 6.0; i++) {
    c = Color.lerp(c, Colors.white, 0.15)!;
  }
  return c;
}

double _ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
