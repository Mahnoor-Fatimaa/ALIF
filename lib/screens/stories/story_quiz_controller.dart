import 'package:flutter/foundation.dart';

import '../../models/stories/story_quiz.dart';

/// What the quiz says about the child's last pick.
enum QuizFeedback {
  /// Nothing picked yet on this question.
  none,

  /// The right answer: "شاباش! بالکل درست جواب"; the next question opens.
  correct,

  /// Not this one: "دوبارہ کوشش کریں!"; the child stays on the question.
  tryAgain,
}

/// One quiz attempt on a story (Stitch `alif_story_quiz_1`), with no UI.
///
/// Rules (approved plan, Phase 5):
/// * one question at a time; a pick is judged at once (no confirm step);
/// * a wrong pick keeps the child on the question until they find the
///   right answer; only then does "اگلا سوال" / "ختم کریں" work;
/// * the score counts questions answered right on the **first** pick.
///   A wrong first pick loses that point for good; later picks never
///   change the score, so it is between 0 and the number of questions.
///
/// A new attempt is a new controller: nothing carries over.
class StoryQuizController extends ChangeNotifier {
  StoryQuizController({
    required List<QuizQuestion> questions,
    required this.source,
    DateTime Function()? clock,
  }) : questions = List.unmodifiable(questions),
       _firstPickRight = List.filled(questions.length, null),
       _clock = clock ?? DateTime.now {
    if (questions.isEmpty) {
      throw ArgumentError.value(questions, 'questions', 'must not be empty');
    }
  }

  final List<QuizQuestion> questions;
  final QuizQuestionSource source;
  final DateTime Function() _clock;

  /// Per question: null until the first pick, then whether it was right.
  final List<bool?> _firstPickRight;

  int _index = 0;
  int? _selected;
  QuizFeedback _feedback = QuizFeedback.none;
  bool _completed = false;

  int get index => _index;
  int get total => questions.length;
  QuizQuestion get question => questions[_index];

  /// The option the child picked last on this question.
  int? get selected => _selected;
  QuizFeedback get feedback => _feedback;

  /// The current question has been answered right (perhaps after retries).
  bool get answered => _feedback == QuizFeedback.correct;
  bool get isLast => _index == total - 1;
  bool get completed => _completed;

  /// Header progress, as in the design: 1/3 on the first question.
  double get progress => (_index + 1) / total;

  /// Questions answered right on the first pick so far.
  int get score => _firstPickRight.where((right) => right == true).length;

  /// Picks [option] on the current question. Ignored after the right
  /// answer was found, after completion, or for an option that does not
  /// exist. Returns whether the pick was right.
  bool select(int option) {
    if (_completed || answered) return false;
    if (option < 0 || option >= question.options.length) return false;
    final right = option == question.correctIndex;
    _firstPickRight[_index] ??= right;
    _selected = option;
    _feedback = right ? QuizFeedback.correct : QuizFeedback.tryAgain;
    notifyListeners();
    return right;
  }

  /// Moves to the next question once this one is answered. Returns false
  /// (and does nothing) otherwise, or on the last question.
  bool next() {
    if (_completed || !answered || isLast) return false;
    _index++;
    _selected = null;
    _feedback = QuizFeedback.none;
    notifyListeners();
    return true;
  }

  /// Ends the attempt once the last question is answered and returns its
  /// record. Returns null if it cannot end yet or already ended, so a
  /// double tap can never produce two attempts.
  QuizAttempt? finish() {
    if (_completed || !answered || !isLast) return null;
    _completed = true;
    notifyListeners();
    return QuizAttempt(
      takenAt: _clock(),
      totalQuestions: total,
      correctFirstTry: score,
      questionSource: source,
    );
  }
}
