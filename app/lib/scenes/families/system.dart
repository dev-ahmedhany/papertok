import '../system/update_required_scene.dart';
import 'core.dart';

/// The system family: scenes the SERVER builds (never written into reels).
/// update_required replaces a reel this app version is too old to show.
final Map<String, SceneBuilder> systemScenes = {
  'update_required': (s, a) => UpdateRequiredScene(scene: s, accent: a),
};
