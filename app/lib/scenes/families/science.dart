import '../science/cell_scene.dart';
import '../science/coord_plot_scene.dart';
import '../science/distribution_scene.dart';
import '../science/dna_scene.dart';
import '../science/equation_scene.dart';
import '../science/matrix_scene.dart';
import '../science/molecule_scene.dart';
import '../science/network_scene.dart';
import '../science/neural_net_scene.dart';
import '../science/orbit_scene.dart';
import '../science/vector_field_scene.dart';
import '../science/wave_scene.dart';
import '../science/geometry_scene.dart';
import '../science/phase_diagram_scene.dart';
import '../science/circuit_scene.dart';
import '../science/map_pins_scene.dart';
import '../science/magnitude_scene.dart';
import '../science/unit_convert_scene.dart';
import 'core.dart';

/// The science family: equations, networks, physics and biology pictures drawn with CustomPainter.
final Map<String, SceneBuilder> scienceScenes = {
  'equation': (s, a) => EquationScene(scene: s, accent: a),
  'network': (s, a) => NetworkScene(scene: s, accent: a),
  'neural_net': (s, a) => NeuralNetScene(scene: s, accent: a),
  'matrix': (s, a) => MatrixScene(scene: s, accent: a),
  'distribution': (s, a) => DistributionScene(scene: s, accent: a),
  'wave': (s, a) => WaveScene(scene: s, accent: a),
  'cell': (s, a) => CellScene(scene: s, accent: a),
  'coord_plot': (s, a) => CoordPlotScene(scene: s, accent: a),
  'dna': (s, a) => DnaScene(scene: s, accent: a),
  'molecule': (s, a) => MoleculeScene(scene: s, accent: a),
  'orbit': (s, a) => OrbitScene(scene: s, accent: a),
  'vector_field': (s, a) => VectorFieldScene(scene: s, accent: a),
  'geometry': (s, a) => GeometryScene(scene: s, accent: a),
  'phase_diagram': (s, a) => PhaseDiagramScene(scene: s, accent: a),
  'circuit': (s, a) => CircuitScene(scene: s, accent: a),
  'map_pins': (s, a) => MapPinsScene(scene: s, accent: a),
  'magnitude': (s, a) => MagnitudeScene(scene: s, accent: a),
  'unit_convert': (s, a) => UnitConvertScene(scene: s, accent: a),
};
