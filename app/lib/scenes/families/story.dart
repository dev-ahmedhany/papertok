import '../story/quiz_scenes.dart';
import '../story/reveal_scenes.dart';
import '../story/talk_scenes.dart';
import 'core.dart';

/// The story family: interactive and narrative scenes (quizzes, polls, flip cards, dialogue...).
final Map<String, SceneBuilder> storyScenes = {
  'quiz': (s, a) => QuizScene(scene: s, accent: a),
  'true_false': (s, a) => TrueFalseScene(scene: s, accent: a),
  'poll': (s, a) => PollScene(scene: s, accent: a),
  'guess_number': (s, a) => GuessNumberScene(scene: s, accent: a),
  'flip_card': (s, a) => FlipCardScene(scene: s, accent: a),
  'slider_compare': (s, a) => SliderCompareScene(scene: s, accent: a),
  'dialogue': (s, a) => DialogueScene(scene: s, accent: a),
  'headline': (s, a) => HeadlineScene(scene: s, accent: a),
  'takeaway': (s, a) => TakeawayScene(scene: s, accent: a),
  'hot_take': (s, a) => HotTakeScene(scene: s, accent: a),
  'countdown': (s, a) => CountdownScene(scene: s, accent: a),
  'emoji_burst': (s, a) => EmojiBurstScene(scene: s, accent: a),
  'split_screen': (s, a) => SplitScreenScene(scene: s, accent: a),
  'question': (s, a) => QuestionScene(scene: s, accent: a),
  'surprise_fact': (s, a) => SurpriseFactScene(scene: s, accent: a),
  'recap': (s, a) => RecapScene(scene: s, accent: a),
  'did_you_know': (s, a) => DidYouKnowScene(scene: s, accent: a),
  'next_step': (s, a) => NextStepScene(scene: s, accent: a),
};
