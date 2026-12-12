import '../science/distribution_scene.dart';
import '../science/equation_scene.dart';
import '../science/matrix_scene.dart';
import '../science/network_scene.dart';
import '../science/neural_net_scene.dart';
import '../science/wave_scene.dart';
import 'core.dart';

/// The science family: equations, networks, physics and biology pictures drawn with CustomPainter.
final Map<String, SceneBuilder> scienceScenes = {
  'equation': (s, a) => EquationScene(scene: s, accent: a),
  'network': (s, a) => NetworkScene(scene: s, accent: a),
  'neural_net': (s, a) => NeuralNetScene(scene: s, accent: a),
  'matrix': (s, a) => MatrixScene(scene: s, accent: a),
  'distribution': (s, a) => DistributionScene(scene: s, accent: a),
  'wave': (s, a) => WaveScene(scene: s, accent: a),
};
