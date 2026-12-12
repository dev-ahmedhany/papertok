import '../charts/bars.dart';
import '../charts/lines.dart';
import '../charts/rings.dart';
import '../charts/tables.dart';
import 'core.dart';

/// The charts family: numbers drawn as shapes. Every chart labels its data directly and never relies on colour alone.
final Map<String, SceneBuilder> chartsScenes = {
  'bar': (s, a) => BarScene(scene: s, accent: a),
  'stacked_bar': (s, a) => StackedBarScene(scene: s, accent: a),
  'histogram': (s, a) => HistogramScene(scene: s, accent: a),
  'error_bars': (s, a) => ErrorBarsScene(scene: s, accent: a),
  'ranking': (s, a) => RankingScene(scene: s, accent: a),
  'before_after': (s, a) => BeforeAfterScene(scene: s, accent: a),
  'donut': (s, a) => DonutScene(scene: s, accent: a),
  'gauge': (s, a) => GaugeScene(scene: s, accent: a),
  'percent_ring': (s, a) => PercentRingScene(scene: s, accent: a),
  'waffle': (s, a) => WaffleScene(scene: s, accent: a),
  'big_counter': (s, a) => BigCounterScene(scene: s, accent: a),
  'delta': (s, a) => DeltaScene(scene: s, accent: a),
  'line': (s, a) => LineScene(scene: s, accent: a),
  'sparkline': (s, a) => SparklineScene(scene: s, accent: a),
  'scatter': (s, a) => ScatterScene(scene: s, accent: a),
  'timeline_chart': (s, a) => TimelineChartScene(scene: s, accent: a),
  'mini_table': (s, a) => MiniTableScene(scene: s, accent: a),
  'heat_grid': (s, a) => HeatGridScene(scene: s, accent: a),
};
