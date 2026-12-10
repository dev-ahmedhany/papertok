import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import 'compare_scene.dart';
import 'hook_scene.dart';
import 'outro_scene.dart';
import 'point_scene.dart';
import 'stat_scene.dart';
import 'steps_scene.dart';
import 'why_scene.dart';

/// Picks the widget for a scene type.
Widget buildScene(Scene scene, Color accent) {
  final type = scene.type;
  switch (type) {
    case 'hook':
      return HookScene(scene: scene, accent: accent);
    case 'point':
      return PointScene(scene: scene, accent: accent);
    case 'stat':
      return StatScene(scene: scene, accent: accent);
    case 'compare':
      return CompareScene(scene: scene, accent: accent);
    case 'steps':
      return StepsScene(scene: scene, accent: accent);
    case 'why':
      return WhyScene(scene: scene, accent: accent);
    case 'outro':
      return OutroScene(scene: scene, accent: accent);
  }
  throw UnsupportedError('Unknown scene type: $type');
}
