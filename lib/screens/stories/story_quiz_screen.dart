import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../models/stories/generated_story.dart';
import '../../services/audio_service.dart';
import '../../services/stories/narrator.dart';
import '../../services/stories/stories_scope.dart';
import '../../services/stories/story_quiz_source.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import 'story_quiz_controller.dart';
import 'widgets/quiz_parts.dart';
import 'widgets/stories_parts.dart';

/// The story quiz (Stitch `alif_story_quiz_1`, SRS FR18), opened by
/// "ٹیسٹ شروع کریں" on the Story Completed pop-up.
///
/// Every visit is a new attempt: it asks [StoriesServices.quizSource] for
/// questions about this very story (stored stories: their team-written
/// set; AI stories: a fresh set from the backend, pending) and validates
/// them. Finishing appends one [QuizAttempt] to the story in the selected
/// child's history and shows the Test Completed pop-up
/// (`alif_story_quiz_2`), whose "آگے بڑھیں" returns to Stories & Poems.
/// Back leaves to the reader; an unfinished attempt is never saved.
class StoryQuizScreen extends StatefulWidget {
  const StoryQuizScreen({super.key, required this.storyId});

  /// The id of the story in the selected child's history.
  final String storyId;

  @override
  State<StoryQuizScreen> createState() => _StoryQuizScreenState();
}

enum _Phase { loading, unavailable, ready }

class _StoryQuizScreenState extends State<StoryQuizScreen>
    with WidgetsBindingObserver {
  late final StoriesServices _services;
  late final AudioService _audio;
  GeneratedStory? _story;
  bool _ready = false;

  _Phase _phase = _Phase.loading;
  int _load = 0; // the latest question request; older answers are ignored
  StoryQuizController? _quiz;
  bool _finishing = false;

  Narrator? _narrator;
  bool? _voice; // null until the first tap on the speaker
  String? _hint; // speaker status, shown until the child picks an answer

  /// The Next / Finish button, scrolled into view after a right answer.
  final _nextKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    WidgetsBinding.instance.addObserver(this);
    _services = StoriesScope.of(context);
    _audio = AudioScope.read(context);
    _audio.stop();
    final childId = SessionScope.read(context).selectedChild?.id;
    _story = childId == null
        ? null
        : _services.history.find(childId, widget.storyId);
    if (_story != null) _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final story = _story!;
    final load = ++_load;
    if (_phase != _Phase.loading) setState(() => _phase = _Phase.loading);
    try {
      final questions = await fetchQuizQuestions(_services.quizSource, story);
      if (!mounted || load != _load) return;
      _quiz?.dispose();
      setState(() {
        _quiz = StoryQuizController(
          questions: questions,
          source: _services.quizSource.sourceFor(story),
        );
        _phase = _Phase.ready;
      });
    } catch (e) {
      debugPrint('StoryQuizScreen: no questions for ${story.id} ($e)');
      if (!mounted || load != _load) return;
      setState(() => _phase = _Phase.unavailable);
    }
  }

  void _select(int option) {
    final quiz = _quiz;
    if (quiz == null || quiz.completed || quiz.answered) return;
    final right = quiz.select(option);
    _narrator?.stop();
    if (right) _audio.playGreetingChirp(); // never a sound for a wrong pick
    setState(() => _hint = null);
    // On small phones the feedback line pushes Next below the screen edge;
    // bring it into view once it can be tapped.
    if (right) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _nextKey.currentContext;
        if (!mounted || target == null) return;
        final still = MediaQuery.of(context).disableAnimations;
        Scrollable.ensureVisible(
          target,
          duration: still ? Duration.zero : AlifMotion.surfaceEnter,
          curve: AlifMotion.surfaceEnterCurve,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    }
  }

  /// The app went to the background: stop reading the question aloud.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (_narrator == null) return;
    _narrator?.stop();
    if (_hint != null && mounted) setState(() => _hint = null);
  }

  void _next() {
    final quiz = _quiz;
    if (quiz == null) return;
    if (quiz.isLast) {
      _finish();
    } else if (quiz.next()) {
      _narrator?.stop();
      setState(() => _hint = null);
    }
  }

  Future<void> _finish() async {
    final quiz = _quiz;
    final story = _story;
    if (quiz == null || story == null || _finishing) return;
    final attempt = quiz.finish();
    if (attempt == null) return;
    _finishing = true;
    final saved = await _services.history.addQuizAttempt(
      story.childId,
      story.id,
      attempt,
    );
    if (!mounted) return;
    setState(() {});
    await showQuizCompleteDialog(
      context,
      score: attempt.correctFirstTry,
      total: attempt.totalQuestions,
      saved: saved,
      onContinue: _continue,
    );
  }

  /// "آگے بڑھیں": back to Stories & Poems (approved plan).
  void _continue() {
    if (!mounted) return;
    Navigator.of(context).popUntil(
      (route) => route.settings.name == AppRoutes.stories || route.isFirst,
    );
  }

  Future<void> _speak() async {
    final quiz = _quiz;
    if (quiz == null) return;
    if (!_audio.soundOn) {
      setState(() => _hint = 'آواز بند ہے');
      return;
    }
    final narrator = _narrator ??= _services.newNarrator();
    final voice = _voice ??= await narrator.prepare();
    if (!mounted) return;
    if (!voice) {
      setState(() => _hint = 'اُردو آواز دستیاب نہیں');
      return;
    }
    final index = quiz.index;
    setState(() => _hint = 'سوال پڑھا جا رہا ہے...');
    await narrator.speak(quiz.question.prompt);
    if (mounted && quiz.index == index && _hint != null) {
      setState(() => _hint = null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _load++; // a late answer finds nothing to update
    _narrator?.dispose();
    _audio.stop();
    _quiz?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quiz = _phase == _Phase.ready ? _quiz : null;
    return AlifScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuizHeader(
            onBack: () => Navigator.of(context).maybePop(),
            counter: quiz == null
                ? null
                : quizCounterLabel(quiz.index + 1, quiz.total),
            progress: quiz?.progress,
          ),
          Expanded(
            child: FillScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlifSpacing.pageMargin,
                  vertical: AlifSpacing.gutterLg,
                ),
                child: switch (_phase) {
                  // Message cards keep their own height (the scroll view
                  // stretches its child to the screen).
                  _ when _story == null => const Align(
                    alignment: Alignment.topCenter,
                    child: StoriesMessageCard(
                      icon: Symbols.menu_book,
                      message: 'یہ کہانی نہیں مل سکی',
                    ),
                  ),
                  _Phase.loading => const _Loading(),
                  _Phase.unavailable => Align(
                    alignment: Alignment.topCenter,
                    child: StoriesMessageCard(
                      icon: Symbols.quiz,
                      message:
                          'ابھی ٹیسٹ تیار نہیں ہو سکا۔ تھوڑی دیر بعد کوشش کریں!',
                      action: StoriesBlockButton(
                        icon: Symbols.refresh,
                        label: 'دوبارہ کوشش کریں',
                        urdu: true,
                        style: StoriesButtonStyle.yellow,
                        onPressed: _loadQuestions,
                      ),
                    ),
                  ),
                  _Phase.ready => _QuizBody(
                    quiz: quiz!,
                    hint: _hint,
                    onSpeak: _speak,
                    onSelect: _select,
                    onNext: _finishing ? null : _next,
                    nextKey: _nextKey,
                  ),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(color: AlifColors.sunnyYellow),
        SizedBox(height: AlifSpacing.gutterMd),
        UrduText(
          'سوال تیار ہو رہے ہیں...',
          color: AlifColors.onPrimary,
          align: TextAlign.center,
        ),
      ],
    );
  }
}

/// Question card, options, feedback line and "اگلا سوال" / "ختم کریں"
/// (`flex flex-col justify-between gap-gutter-lg`).
class _QuizBody extends StatelessWidget {
  const _QuizBody({
    required this.quiz,
    required this.hint,
    required this.onSpeak,
    required this.onSelect,
    required this.onNext,
    required this.nextKey,
  });

  final StoryQuizController quiz;
  final String? hint;
  final VoidCallback onSpeak;
  final ValueChanged<int> onSelect;
  final VoidCallback? onNext;
  final Key nextKey;

  @override
  Widget build(BuildContext context) {
    final question = quiz.question;
    final feedback = switch (quiz.feedback) {
      QuizFeedback.correct => 'شاباش! بالکل درست جواب',
      QuizFeedback.tryAgain => 'دوبارہ کوشش کریں!',
      QuizFeedback.none => hint,
    };
    final canGoOn = quiz.answered && !quiz.completed && onNext != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        QuizQuestionCard(
          key: ValueKey('question-${quiz.index}'),
          prompt: question.prompt,
          onSpeak: onSpeak,
        ),
        const SizedBox(height: AlifSpacing.gutterLg),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, option) in question.options.indexed) ...[
              if (i > 0) const SizedBox(height: AlifSpacing.gutterSm),
              QuizOptionButton(
                letter: quizOptionLetters[i],
                text: option,
                selected: quiz.selected == i,
                onTap: quiz.answered ? null : () => onSelect(i),
              ),
            ],
          ],
        ),
        const SizedBox(height: AlifSpacing.gutterLg),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (feedback != null) ...[
              Semantics(
                liveRegion: true,
                child: UrduText(
                  feedback,
                  size: 15,
                  color: AlifColors.onPrimary,
                  align: TextAlign.center,
                  height: 2,
                ),
              ),
              const SizedBox(height: AlifSpacing.gutterSm),
            ],
            StoriesBlockButton(
              key: nextKey,
              icon: Symbols.arrow_back,
              label: quiz.isLast ? 'ختم کریں' : 'اگلا سوال',
              urdu: true,
              style: StoriesButtonStyle.yellow,
              onPressed: canGoOn ? onNext : null,
            ),
          ],
        ),
      ],
    );
  }
}
