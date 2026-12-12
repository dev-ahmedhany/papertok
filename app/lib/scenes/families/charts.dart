import '../charts/bars.dart';
import 'core.dart';

/// The charts family: numbers drawn as shapes. Every chart labels its data directly and never relies on colour alone.
final Map<String, SceneBuilder> chartsScenes = {
  'bar': (s, a) => BarScene(scene: s, accent: a),
  'stacked_bar': (s, a) => StackedBarScene(scene: s, accent: a),
  'histogram': (s, a) => HistogramScene(scene: s, accent: a),
  'error_bars': (s, a) => ErrorBarsScene(scene: s, accent: a),
  'ranking': (s, a) => RankingScene(scene: s, accent: a),
  'before_after': (s, a) => BeforeAfterScene(scene: s, accent: a),
};
