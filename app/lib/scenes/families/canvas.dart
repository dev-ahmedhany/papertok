import '../canvas/canvas_scene.dart';
import 'core.dart';

/// The canvas family: one type made of primitives (text, counter, bar, line, arrow, shape, icon, emoji).
final Map<String, SceneBuilder> canvasScenes = {
  'canvas': (scene, accent) => CanvasScene(scene: scene, accent: accent),
};
