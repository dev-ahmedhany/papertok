import '../meta/meta_people.dart';
import '../meta/meta_results.dart';
import '../meta/meta_text.dart';
import 'core.dart';

/// The meta family: scenes about the paper itself (who wrote it, where it appeared, its limits, its code).
final Map<String, SceneBuilder> metaScenes = {
  'authors': (s, a) => AuthorsScene(scene: s, accent: a),
  'venue': (s, a) => VenueScene(scene: s, accent: a),
  'code_link': (s, a) => CodeLinkScene(scene: s, accent: a),
  'dataset': (s, a) => DatasetScene(scene: s, accent: a),
  'read_pdf': (s, a) => ReadPdfScene(scene: s, accent: a),
  'benchmark_table': (s, a) => BenchmarkTableScene(scene: s, accent: a),
  'result_highlight': (s, a) => ResultHighlightScene(scene: s, accent: a),
  'compute_cost': (s, a) => ComputeCostScene(scene: s, accent: a),
  'limitation': (s, a) => LimitationScene(scene: s, accent: a),
  'open_questions': (s, a) => OpenQuestionsScene(scene: s, accent: a),
  'future_work': (s, a) => FutureWorkScene(scene: s, accent: a),
  'method_recipe': (s, a) => MethodRecipeScene(scene: s, accent: a),
  'reproducibility': (s, a) => ReproducibilityScene(scene: s, accent: a),
  'ethics_note': (s, a) => EthicsNoteScene(scene: s, accent: a),
  'field_context': (s, a) => FieldContextScene(scene: s, accent: a),
  'related_reel': (s, a) => RelatedReelScene(scene: s, accent: a),
};
