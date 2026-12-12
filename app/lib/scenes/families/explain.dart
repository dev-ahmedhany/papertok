import '../explain/contrast.dart';
import '../explain/words.dart';
import 'core.dart';

/// The explain family: scenes that make an idea easy to understand.
final Map<String, SceneBuilder> explainScenes = {
  'definition': (s, a) => DefinitionScene(scene: s, accent: a),
  'analogy': (s, a) => AnalogyScene(scene: s, accent: a),
  'eli5': (s, a) => Eli5Scene(scene: s, accent: a),
  'tldr': (s, a) => TldrScene(scene: s, accent: a),
  'faq': (s, a) => FaqScene(scene: s, accent: a),
  'glossary': (s, a) => GlossaryScene(scene: s, accent: a),
  'myth_fact': (s, a) => MythFactScene(scene: s, accent: a),
  'pros_cons': (s, a) => ProsConsScene(scene: s, accent: a),
  'cause_effect': (s, a) => CauseEffectScene(scene: s, accent: a),
  'matrix_2x2': (s, a) => Matrix2x2Scene(scene: s, accent: a),
  'venn': (s, a) => VennScene(scene: s, accent: a),
  'checklist': (s, a) => ChecklistScene(scene: s, accent: a),
};
