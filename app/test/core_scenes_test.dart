import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/scenes/families/core.dart';

import 'support/scene_harness.dart';

/// The 8 core scenes through the shared harness (360x640, text x1 / x2, reduced motion).
void main() {
  for (final type in coreScenes.keys) {
    group(type, () => SceneHarness.run(type));
  }
}
