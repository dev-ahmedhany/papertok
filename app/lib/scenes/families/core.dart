import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../compare_scene.dart';
import '../hook_scene.dart';
import '../outro_scene.dart';
import '../point_scene.dart';
import '../quote_scene.dart';
import '../stat_scene.dart';
import '../steps_scene.dart';
import '../why_scene.dart';

/// Draws one scene. Every scene family exports a `Map<String, SceneBuilder>`.
typedef SceneBuilder = Widget Function(Scene scene, Color accent);

/// The core family: the 8 scene types of the first app versions.
final Map<String, SceneBuilder> coreScenes = {
  'hook': (s, a) => HookScene(scene: s, accent: a),
  'point': (s, a) => PointScene(scene: s, accent: a),
  'stat': (s, a) => StatScene(scene: s, accent: a),
  'compare': (s, a) => CompareScene(scene: s, accent: a),
  'steps': (s, a) => StepsScene(scene: s, accent: a),
  'quote': (s, a) => QuoteScene(scene: s, accent: a),
  'why': (s, a) => WhyScene(scene: s, accent: a),
  'outro': (s, a) => OutroScene(scene: s, accent: a),
};
