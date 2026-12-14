import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../api/models.dart';
import 'families/canvas.dart';
import 'families/charts.dart';
import 'families/core.dart';
import 'families/explain.dart';
import 'families/meta.dart';
import 'families/science.dart';
import 'families/story.dart';
import 'families/system.dart';

/// Every scene family merged: type -> builder. A new family only adds one line here.
final Map<String, SceneBuilder> sceneRegistry = {
  ...coreScenes,
  ...chartsScenes,
  ...explainScenes,
  ...scienceScenes,
  ...storyScenes,
  ...metaScenes,
  ...canvasScenes,
  ...systemScenes,
};

/// Scene types this app version can draw.
Set<String> get knownSceneTypes => sceneRegistry.keys.toSet();

bool isKnownScene(Scene scene) => sceneRegistry.containsKey(scene.type);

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

/// Most fallbacks followed in a row (same cap as the server).
const int maxFallbackHops = 5;

/// What to draw for [scene]: itself if known, else its embedded fallback, else THAT one's
/// fallback, and so on (up to [maxFallbackHops]); null if the chain ends unknown. The result
/// keeps the original timing and audio.
Scene? resolveScene(Scene scene) {
  if (isKnownScene(scene)) return scene;
  var f = scene.fallback;
  for (var hop = 0; f != null && hop < maxFallbackHops; hop++) {
    if (isKnownScene(f)) {
      return Scene(
        type: f.type,
        ms: scene.ms,
        data: f.data,
        audio: scene.audio,
        audioMs: scene.audioMs,
      );
    }
    f = f.fallback;
  }
  return null;
}

/// The scenes a player should show: unknown ones render their fallback, or are skipped
/// (and reported once), never thrown.
List<Scene> playableScenes(List<Scene> scenes) {
  final out = <Scene>[];
  for (final s in scenes) {
    final r = resolveScene(s);
    if (r != null) {
      out.add(r);
    } else {
      reportUnknownScene(s.type);
    }
  }
  return out;
}

/// Picks the widget for a scene type. Unknown types draw nothing (the player skips them anyway).
Widget buildScene(Scene scene, Color accent) {
  final r = resolveScene(scene);
  if (r == null) {
    reportUnknownScene(scene.type);
    return const SizedBox.shrink();
  }
  return sceneRegistry[r.type]!(r, accent);
}
