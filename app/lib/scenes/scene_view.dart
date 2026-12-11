import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../api/models.dart';
import 'compare_scene.dart';
import 'hook_scene.dart';
import 'outro_scene.dart';
import 'point_scene.dart';
import 'quote_scene.dart';
import 'stat_scene.dart';
import 'steps_scene.dart';
import 'why_scene.dart';

/// Scene types this app version can draw.
const Set<String> knownSceneTypes = {
  'hook',
  'point',
  'stat',
  'compare',
  'steps',
  'quote',
  'why',
  'outro',
};

bool isKnownScene(Scene scene) => knownSceneTypes.contains(scene.type);

/// Stable message: Sentry groups every unknown type into ONE issue; the type is a tag.
const String unknownSceneMessage = 'Unknown scene type skipped';

/// Called once per unknown type. Tests replace it; by default it tells Sentry
/// (a no-op when Sentry is not initialised, e.g. debug builds).
void Function(String type) unknownSceneReporter = (type) {
  Sentry.captureMessage(
    unknownSceneMessage,
    level: SentryLevel.warning,
    withScope: (scope) => scope.setTag('scene_type', type),
  );
};

final Set<String> _reported = {};

/// Reports an unknown scene type — only the first time we see it.
void reportUnknownScene(String type) {
  if (_reported.add(type)) unknownSceneReporter(type);
}

/// The scenes a player should show: unknown ones are skipped (and reported once), never thrown.
List<Scene> playableScenes(List<Scene> scenes) {
  final out = <Scene>[];
  for (final s in scenes) {
    if (isKnownScene(s)) {
      out.add(s);
    } else {
      reportUnknownScene(s.type);
    }
  }
  return out;
}

/// Picks the widget for a scene type. Unknown types draw nothing (the player skips them anyway).
Widget buildScene(Scene scene, Color accent) {
  switch (scene.type) {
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
    case 'quote':
      return QuoteScene(scene: scene, accent: accent);
    case 'why':
      return WhyScene(scene: scene, accent: accent);
    case 'outro':
      return OutroScene(scene: scene, accent: accent);
  }
  reportUnknownScene(scene.type);
  return const SizedBox.shrink();
}
