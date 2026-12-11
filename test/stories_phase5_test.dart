// Module 6 (Stories & Poems), Phase 5: the story comprehension quiz
// (Stitch `alif_story_quiz_1` / `_2`, SRS FR18): question retrieval and
// validation, retry-until-correct, first-try scoring, the Test Completed
// pop-up and saving every attempt on the story.

import 'dart:async';

import 'package:alif/app.dart';
import 'package:alif/core/routes/app_routes.dart';
import 'package:alif/models/stories/generated_story.dart';
import 'package:alif/models/stories/story_options.dart';
import 'package:alif/models/stories/story_quiz.dart';
import 'package:alif/models/stories/story_request.dart';
import 'package:alif/models/stories/story_video.dart';
import 'package:alif/screens/home/kids_home_screen.dart';
import 'package:alif/screens/stories/stories_home_screen.dart';
import 'package:alif/screens/stories/story_quiz_controller.dart';
import 'package:alif/screens/stories/story_quiz_screen.dart';
import 'package:alif/screens/stories/story_reader_screen.dart';
import 'package:alif/screens/stories/widgets/quiz_parts.dart';
import 'package:alif/screens/stories/widgets/stories_parts.dart';
import 'package:alif/screens/stories/widgets/story_complete_dialog.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/services/stories/narrator.dart';
import 'package:alif/services/stories/stories_scope.dart';
import 'package:alif/services/stories/stored_stories.dart';
import 'package:alif/services/stories/story_history.dart';
import 'package:alif/services/stories/story_library.dart';
import 'package:alif/services/stories/story_quiz_source.dart';
import 'package:alif/state/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Test data ───────────────────────────────────────────────────────────

/// The bundled stored story (`assets/stories/stored_stories.json`).
const _storedId = 'stored-parrot-yellow-journey';

// Its questions: right answers and one wrong answer each.
const _q1 = 'طوطا کس رنگ کے باغ میں گیا؟';
const _q2 = 'باغ میں طوطے کو کون ملا؟';
const _q3 = 'خرگوش کیا ڈھونڈ رہا تھا؟';
const _right = ['پیلے باغ میں', 'خرگوش', 'میٹھے سیب'];
const _wrong = ['نیلے سمندر میں', 'ہاتھی', 'نیلی گیند'];

const _abc = [
  QuizQuestion(
    prompt: 'پہلا سوال؟',
    options: ['سیب', 'کیلا', 'آم'],
    correctIndex: 0,
  ),
  QuizQuestion(
    prompt: 'دوسرا سوال؟',
    options: ['سیب', 'کیلا', 'آم'],
    correctIndex: 1,
  ),
  QuizQuestion(
    prompt: 'تیسرا سوال؟',
    options: ['سیب', 'کیلا', 'آم'],
    correctIndex: 2,
  ),
];

GeneratedStory _story({
  required String childId,
  String id = 'g1',
  String title = 'طوطے کا پیلا سفر',
  StorySource source = StorySource.storedFallback,
  String? storedStoryId = _storedId,
  List<String> scenes = const ['ایک', 'دو'],
  bool bookmarked = false,
  List<QuizAttempt> attempts = const [],
}) {
  final when = DateTime(2026, 12, 11, 9);
  return GeneratedStory(
    id: id,
    childId: childId,
    title: title,
    scenes: [for (final s in scenes) StoryScene(text: s)],
    source: source,
    requested: const StoryOptions(
      character: StoryCharacter.fox,
      color: StoryColor.red,
      theme: StoryTheme.friendship,
    ),
    contentOptions: StoryOptions.defaults,
    storedStoryId: source == StorySource.storedFallback ? storedStoryId : null,
    fallbackReason: source == StorySource.storedFallback
        ? FallbackReason.backendUnavailable
        : null,
    createdAt: when,
    lastRequestedAt: when,
    bookmarked: bookmarked,
    quizAttempts: attempts,
  );
}

QuizAttempt _attempt(int score, [DateTime? at]) => QuizAttempt(
  takenAt: at ?? DateTime(2026, 12, 11, 10),
  totalQuestions: 3,
  correctFirstTry: score,
  questionSource: QuizQuestionSource.stored,
);

// ── Fakes ───────────────────────────────────────────────────────────────

class _EmptyLibrary implements StoryLibrary {
  @override
  Future<List<StoryVideo>> loadAll() async => const [];
}

/// A question source the test controls: records every request, and can
/// answer now, later (pending), with an error, or with a bad set.
class _FakeQuizSource implements StoryQuizSource {
  _FakeQuizSource([this.questions = _abc]);

  List<QuizQuestion> questions;
  Object? error;
  Completer<List<QuizQuestion>>? pending;
  final requests = <String>[];

  @override
  Future<List<QuizQuestion>> questionsFor(GeneratedStory story) {
    requests.add(story.id);
    final p = pending;
    if (p != null) return p.future;
    final e = error;
    if (e != null) return Future.error(e);
    return Future.value(questions);
  }

  @override
  QuizQuestionSource sourceFor(GeneratedStory story) =>
      story.isAi ? QuizQuestionSource.ai : QuizQuestionSource.stored;
}

/// The bundled stored story, already read from the assets.
class _LoadedCatalog implements StoredStoryCatalog {
  _LoadedCatalog(this.story);

  final StoredStory story;

  @override
  Future<StoredStory?> byId(String id) async => id == story.id ? story : null;

  @override
  Future<StoredStory> fallbackFor(StoryRequest request) async => story;
}

/// A narrator whose utterances the test finishes by hand.
class _FakeNarrator implements Narrator {
  Completer<NarrationEnd>? _current;

  @override
  Future<bool> prepare() async => true;

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) {
    _end(NarrationEnd.stopped);
    return (_current = Completer<NarrationEnd>()).future;
  }

  void finish() => _end(NarrationEnd.finished);

  void _end(NarrationEnd end) {
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(end);
  }

  @override
  Future<void> stop() async => _end(NarrationEnd.stopped);

  bool disposed = false;

  @override
  Future<void> dispose() {
    disposed = true;
    return stop();
  }
}

/// SharedPreferences whose writes the test answers one by one, so writes
/// can overlap and fail on purpose.
class _ScriptedPrefs implements SharedPreferences {
  final writes = <Completer<bool>>[];
  final values = <String>[];

  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) {
    values.add(value);
    final write = Completer<bool>();
    writes.add(write);
    return write.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _drain() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// SharedPreferences whose writes fail (a full or broken disk).
class _FailingPrefs implements SharedPreferences {
  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ── App helpers ─────────────────────────────────────────────────────────

Future<SessionController> _launch(
  WidgetTester tester, {
  required StoriesServices stories,
  Size logicalSize = const Size(390, 844),
  bool soundOn = true,
}) async {
  tester.view
    ..physicalSize = logicalSize * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  SharedPreferences.setMockInitialValues({'onboardingSeen': true});
  late AppPrefs prefs;
  late DemoBackend demo;
  await tester.runAsync(() async {
    prefs = await AppPrefs.load();
    demo = DemoBackend(latency: Duration.zero);
    await demo.auth.signIn(
      email: DemoBackend.demoEmail,
      password: DemoBackend.demoPassword,
    );
  });
  final session = SessionController(
    prefs: prefs,
    auth: demo.auth,
    children: demo.children,
  );
  await session.start();
  await tester.pumpWidget(
    AlifApp(
      session: session,
      audio: AudioService.silent()..setSoundOn(soundOn),
      stories: stories,
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  await _settle(tester);
  await tester.pump(const Duration(milliseconds: 2600));
  await _settle(tester);
  await tester.tap(find.text('Tap to Play').first);
  await tester.pump(const Duration(milliseconds: 500));
  await _settle(tester);
  expect(find.text('Hi Sarah!'), findsOneWidget);
  return session;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await _settle(tester);
}

StoriesServices _services(
  StoryHistory history, {
  StoryQuizSource? quizSource,
  StoredStoryCatalog? storedStories,
  List<_FakeNarrator>? narrators,
}) => StoriesServices.ephemeral(
  library: _EmptyLibrary(),
  storedStories: storedStories,
  history: history,
  quizSource: quizSource,
  newNarrator: () {
    final n = _FakeNarrator();
    narrators?.add(n);
    return n;
  },
);

/// Opens the quiz route directly (from Kids Home) for [storyId].
Future<void> _openQuiz(
  WidgetTester tester,
  String storyId, {
  bool loading = false,
}) async {
  Navigator.of(
    tester.element(find.byType(KidsHomeScreen)),
  ).pushNamed(AppRoutes.storyQuiz, arguments: storyId);
  if (loading) {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  } else {
    await _settle(tester);
  }
  expect(find.byType(StoryQuizScreen), findsOneWidget);
}

Finder _nextButton() =>
    find.bySemanticsLabel(RegExp(r'^(اگلا سوال|ختم کریں)$'));

/// Reads a story to the end with the fake narrator and taps Start Test.
Future<void> _readAndStartTest(
  WidgetTester tester,
  List<_FakeNarrator> narrators,
  int scenes,
) async {
  final narrator = narrators.last;
  for (var i = 0; i < scenes; i++) {
    narrator.finish();
    await _settle(tester);
  }
  expect(find.byType(StoryCompleteDialog), findsOneWidget);
  await _tap(tester, find.bySemanticsLabel('ٹیسٹ شروع کریں'));
  expect(find.byType(StoryCompleteDialog), findsNothing);
  expect(find.byType(StoryQuizScreen), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ── Question sets ─────────────────────────────────────────────────────
  group('validateQuizQuestions', () {
    test('accepts three questions with 2 to 4 options', () {
      validateQuizQuestions(_abc);
    });

    QuizQuestion q({
      String prompt = 'سوال؟',
      List<String> options = const ['ا', 'ب'],
      int correct = 0,
    }) => QuizQuestion(prompt: prompt, options: options, correctIndex: correct);

    final bad = <String, List<QuizQuestion>>{
      'no questions': [],
      'two questions': [q(), q()],
      'four questions': [q(), q(), q(), q()],
      'an empty prompt': [q(prompt: '  '), q(), q()],
      'one option': [
        q(options: ['ا']),
        q(),
        q(),
      ],
      'five options': [
        q(options: ['ا', 'ب', 'ج', 'د', 'ہ']),
        q(),
        q(),
      ],
      'an empty option': [
        q(options: ['ا', ' ']),
        q(),
        q(),
      ],
      'a repeated option': [
        q(options: ['ا', 'ا']),
        q(),
        q(),
      ],
      'a correct index past the options': [q(correct: 2), q(), q()],
      'a negative correct index': [q(correct: -1), q(), q()],
    };
    for (final MapEntry(key: name, value: set) in bad.entries) {
      test('rejects $name', () {
        expect(() => validateQuizQuestions(set), throwsFormatException);
      });
    }
  });

  group('question retrieval', () {
    test('a stored story gets the questions of that stored story, '
        'with their right answers, labelled as stored', () async {
      final source = DefaultStoryQuizSource(stored: AssetStoredStoryCatalog());
      final story = _story(childId: 'kid1');
      final questions = await fetchQuizQuestions(source, story);
      expect([for (final q in questions) q.prompt], [_q1, _q2, _q3]);
      expect([for (final q in questions) q.correctIndex], [0, 1, 0]);
      expect([for (final q in questions) q.options[q.correctIndex]], _right);
      expect(source.sourceFor(story), QuizQuestionSource.stored);
    });

    test('an unknown stored story gets no one else\'s questions', () async {
      final source = DefaultStoryQuizSource(stored: AssetStoredStoryCatalog());
      await expectLater(
        fetchQuizQuestions(
          source,
          _story(childId: 'kid1', storedStoryId: 'stored-unknown'),
        ),
        throwsA(isA<StoryQuizUnavailable>()),
      );
    });

    test('an AI story asks the AI backend, which is pending', () async {
      final source = DefaultStoryQuizSource(stored: AssetStoredStoryCatalog());
      final story = _story(childId: 'kid1', source: StorySource.ai);
      expect(source.sourceFor(story), QuizQuestionSource.ai);
      await expectLater(
        fetchQuizQuestions(source, story),
        throwsA(isA<StoryQuizUnavailable>()),
      );
    });

    test('a malformed set is refused, never shown', () async {
      final source = _FakeQuizSource(_abc.take(2).toList());
      await expectLater(
        fetchQuizQuestions(source, _story(childId: 'kid1')),
        throwsA(isA<StoryQuizUnavailable>()),
      );
    });
  });

  // ── Scoring ───────────────────────────────────────────────────────────
  group('StoryQuizController', () {
    StoryQuizController quiz() => StoryQuizController(
      questions: _abc,
      source: QuizQuestionSource.stored,
      clock: () => DateTime(2026, 12, 11, 12),
    );

    test('all right on the first pick scores 3 / 3', () {
      final c = quiz();
      expect(c.select(0), isTrue);
      expect(c.next(), isTrue);
      expect(c.select(1), isTrue);
      expect(c.next(), isTrue);
      expect(c.select(2), isTrue);
      final attempt = c.finish()!;
      expect(attempt.correctFirstTry, 3);
      expect(attempt.totalQuestions, 3);
      expect(attempt.questionSource, QuizQuestionSource.stored);
      expect(attempt.takenAt, DateTime(2026, 12, 11, 12));
    });

    test('a wrong first pick loses that point even after the right one '
        '(1 right, 2 retried, 3 right = 2 / 3)', () {
      final c = quiz()
        ..select(0)
        ..next();
      expect(c.select(0), isFalse);
      expect(c.feedback, QuizFeedback.tryAgain);
      expect(c.index, 1, reason: 'a wrong pick stays on the question');
      expect(c.next(), isFalse, reason: 'next needs the right answer');
      expect(c.select(1), isTrue);
      expect(c.feedback, QuizFeedback.correct);
      expect(c.score, 1);
      c
        ..next()
        ..select(2);
      expect(c.finish()!.correctFirstTry, 2);
    });

    test('many wrong picks everywhere score 0, never below', () {
      final c = quiz();
      for (var q = 0; q < 3; q++) {
        final right = _abc[q].correctIndex;
        for (var k = 0; k < 5; k++) {
          c.select((right + 1 + k % 2) % 3); // always a wrong option
        }
        expect(c.score, 0);
        c.select(right);
        if (q < 2) c.next();
      }
      expect(c.finish()!.correctFirstTry, 0);
    });

    test('picks after the right answer, unknown options and early or '
        'repeated finishing are ignored', () {
      final c = quiz();
      expect(c.select(7), isFalse);
      expect(c.selected, isNull);
      expect(c.finish(), isNull);
      c.select(0);
      expect(c.select(1), isFalse, reason: 'options lock once right');
      expect(c.selected, 0);
      expect(c.finish(), isNull, reason: 'not on the last question');
      c
        ..next()
        ..select(1)
        ..next()
        ..select(2);
      expect(c.next(), isFalse, reason: 'no question after the last');
      expect(c.finish(), isNotNull);
      expect(c.finish(), isNull, reason: 'one attempt per quiz');
      expect(c.select(0), isFalse);
    });

    test('a new attempt starts from scratch', () {
      final first = quiz()..select(1);
      expect(first.score, 0);
      final second = quiz();
      expect(second.index, 0);
      expect(second.score, 0);
      expect(second.selected, isNull);
      expect(second.feedback, QuizFeedback.none);
      expect(second.completed, isFalse);
      expect(second.select(0), isTrue);
      expect(second.score, 1, reason: 'the old attempt does not count');
    });

    test('progress follows the real question count', () {
      final c = quiz();
      expect(c.progress, closeTo(1 / 3, 1e-9));
      c
        ..select(0)
        ..next();
      expect(c.progress, closeTo(2 / 3, 1e-9));
    });
  });

  // ── Saving attempts ───────────────────────────────────────────────────
  group('quiz attempts in StoryHistory', () {
    test('attempts are appended, kept apart per story and child, survive '
        'a restart, and leave the story itself unchanged', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final history = StoryHistory(persist: prefs);
      await history.recordCreated(
        _story(childId: 'kid1', bookmarked: true, attempts: [_attempt(1)]),
      );
      await history.recordCreated(
        _story(childId: 'kid1', id: 'g2', source: StorySource.ai),
      );
      await history.recordCreated(_story(childId: 'kid2'));
      final before = history.find('kid1', 'g1')!;

      expect(await history.addQuizAttempt('kid1', 'g1', _attempt(2)), isTrue);
      expect(await history.addQuizAttempt('kid1', 'g1', _attempt(3)), isTrue);
      expect(
        await history.addQuizAttempt('kid1', 'missing', _attempt(3)),
        isFalse,
      );

      final reloaded = StoryHistory(persist: prefs);
      final story = reloaded.find('kid1', 'g1')!;
      expect(
        [for (final a in story.quizAttempts) a.correctFirstTry],
        [1, 2, 3],
      );
      expect(reloaded.find('kid1', 'g2')!.quizAttempts, isEmpty);
      expect(reloaded.find('kid2', 'g1')!.quizAttempts, isEmpty);
      expect(story.bookmarked, isTrue);
      expect(story.title, before.title);
      expect(story.requested, before.requested);
      expect(story.contentOptions, before.contentOptions);
      expect(story.createdAt, before.createdAt);
      expect(story.lastRequestedAt, before.lastRequestedAt);
      expect(story.scenes.length, before.scenes.length);
    });

    test('an attempt that cannot be written is reported, not kept', () async {
      final history = StoryHistory(persist: _FailingPrefs());
      await history.recordCreated(_story(childId: 'kid1'));
      expect(await history.addQuizAttempt('kid1', 'g1', _attempt(2)), isFalse);
      expect(history.find('kid1', 'g1')!.quizAttempts, isEmpty);
    });
  });

  group('quiz attempts written while other changes are pending', () {
    test('a failed attempt write keeps a bookmark set meanwhile and is '
        'written out of the device again', () async {
      final prefs = _ScriptedPrefs();
      final history = StoryHistory(persist: prefs);
      final created = history.recordCreated(_story(childId: 'kid1'));
      prefs.writes[0].complete(true);
      await created;

      final adding = history.addQuizAttempt('kid1', 'g1', _attempt(2));
      final marking = history.setBookmarked('kid1', 'g1', true);
      // The bookmark write carries the pending attempt too.
      expect(prefs.values[2], contains('correctFirstTry'));
      prefs.writes[1].complete(false); // the attempt's write fails
      await _drain();
      prefs.writes[2].complete(true);
      expect(prefs.writes, hasLength(4), reason: 'written again');
      prefs.writes[3].complete(true);

      expect(await adding, isFalse);
      await marking;
      final story = history.find('kid1', 'g1')!;
      expect(story.bookmarked, isTrue, reason: 'newer change kept');
      expect(story.quizAttempts, isEmpty);
      expect(prefs.values.last, isNot(contains('correctFirstTry')));
      expect(prefs.values.last, contains('"bookmarked":true'));
    });

    test(
      'a failed attempt never removes another attempt saved meanwhile',
      () async {
        final prefs = _ScriptedPrefs();
        final history = StoryHistory(persist: prefs);
        final created = history.recordCreated(_story(childId: 'kid1'));
        prefs.writes[0].complete(true);
        await created;

        final first = history.addQuizAttempt('kid1', 'g1', _attempt(1));
        final second = history.addQuizAttempt('kid1', 'g1', _attempt(3));
        prefs.writes[1].complete(false);
        await _drain();
        prefs.writes[2].complete(true);
        prefs.writes[3].complete(true);

        expect(await first, isFalse);
        expect(await second, isTrue);
        expect(
          [
            for (final a in history.find('kid1', 'g1')!.quizAttempts)
              a.correctFirstTry,
          ],
          [3],
        );
      },
    );

    test('a failed write removes only the entry it added', () async {
      final prefs = _ScriptedPrefs();
      final history = StoryHistory(persist: prefs);
      final created = history.recordCreated(
        _story(childId: 'kid1', attempts: [_attempt(1)]),
      );
      prefs.writes[0].complete(true);
      await created;
      final adding = history.addQuizAttempt('kid1', 'g1', _attempt(2));
      prefs.writes[1].complete(false);
      await _drain();
      prefs.writes[2].complete(true);
      expect(await adding, isFalse);
      expect(
        [
          for (final a in history.find('kid1', 'g1')!.quizAttempts)
            a.correctFirstTry,
        ],
        [1],
        reason: 'the earlier attempt is kept',
      );
    });
  });

  // ── The shared TTS engine ─────────────────────────────────────────────
  group('TtsNarrator on the shared flutter_tts channel', () {
    const channel = MethodChannel('flutter_tts');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'getDefaultVoice' => {'name': 'en-us-x', 'locale': 'en-US'},
          'isLanguageAvailable' || 'isLanguageInstalled' => true,
          _ => 1,
        };
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    // An event from the native engine (completion, cancel, ...).
    Future<void> engine(String method) async {
      await _drain();
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method)),
        (_) {},
      );
      await _drain();
    }

    Future<NarrationEnd> ended(Future<NarrationEnd> f) =>
        f.timeout(const Duration(seconds: 2));

    test('the reader still hears its own completions after the quiz '
        'narrator spoke and closed, and its language is set again', () async {
      final reader = TtsNarrator();
      expect(await reader.prepare(), isTrue);
      final scene1 = reader.speak('ایک');
      await engine('speak.onComplete');
      expect(await ended(scene1), NarrationEnd.finished);

      // The quiz opens above the reader with its own narrator.
      final quiz = TtsNarrator();
      expect(await quiz.prepare(), isTrue);
      final question = quiz.speak('سوال');
      await engine('speak.onComplete');
      expect(await ended(question), NarrationEnd.finished);
      await quiz.dispose();
      expect(calls, contains('setVoice'), reason: 'default voice restored');

      // Back on the reader: the next scene must still end normally.
      calls.clear();
      final scene2 = reader.speak('دو');
      await engine('speak.onComplete');
      expect(await ended(scene2), NarrationEnd.finished);
      expect(calls.indexOf('setLanguage'), lessThan(calls.indexOf('speak')));
      await reader.dispose();
    });

    test('a new request stops the last one; a late cancel event does not '
        'end the new one', () async {
      final n = TtsNarrator();
      await n.prepare();
      final first = n.speak('ایک');
      await _drain();
      final second = n.speak('دو');
      expect(await ended(first), NarrationEnd.stopped);
      await engine('speak.onCancel'); // late, from the first utterance
      var done = false;
      unawaited(second.then((_) => done = true));
      await _drain();
      expect(done, isFalse);
      await engine('speak.onComplete');
      expect(await ended(second), NarrationEnd.finished);
      await n.dispose();
    });

    test('leaving while speaking stops it; late events after disposal are '
        'harmless', () async {
      final n = TtsNarrator();
      await n.prepare();
      final speaking = n.speak('ایک');
      await _drain();
      await n.dispose();
      expect(await ended(speaking), NarrationEnd.stopped);
      expect(calls, contains('stop'));
      await engine('speak.onComplete');
      await engine('speak.onError');
    });
  });

  // ── The quiz in the app ───────────────────────────────────────────────
  testWidgets('read → Start Test → stored questions → retry → 2 / 3 saved → '
      '"آگے بڑھیں" → Stories; a second reading gives a fresh quiz', (
    tester,
  ) async {
    final history = StoryHistory();
    final narrators = <_FakeNarrator>[];
    // The real bundled stored story, read up front: asset I/O is real
    // async, which the widget test's fake clock never waits for.
    final bundled = await tester.runAsync(
      () => AssetStoredStoryCatalog().byId(_storedId),
    );
    final catalog = _LoadedCatalog(bundled!);
    final session = await _launch(
      tester,
      stories: _services(history, narrators: narrators, storedStories: catalog),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId, bookmarked: true));

    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('طوطے کا پیلا سفر'));
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    await _readAndStartTest(tester, narrators, 2);
    expect(
      tester.widget<StoryQuizScreen>(find.byType(StoryQuizScreen)).storyId,
      'g1',
    );

    // Question 1: right on the first pick.
    expect(find.text(_q1), findsOneWidget);
    expect(find.text('۱ / ۳'), findsOneWidget);
    expect(find.text('اگلا سوال'), findsOneWidget);
    await _tap(tester, find.text(_right[0]));
    expect(find.text('شاباش! بالکل درست جواب'), findsOneWidget);
    await _tap(tester, _nextButton());

    // Question 2: wrong first, the child stays, then right.
    expect(find.text(_q2), findsOneWidget);
    expect(find.text('۲ / ۳'), findsOneWidget);
    await _tap(tester, find.text(_wrong[1]));
    expect(find.text('دوبارہ کوشش کریں!'), findsOneWidget);
    await _tap(tester, _nextButton()); // locked until right
    expect(find.text(_q2), findsOneWidget);
    expect(find.text('۲ / ۳'), findsOneWidget);
    await _tap(tester, find.text(_wrong[1])); // the same wrong pick again
    await _tap(tester, find.text(_right[1]));
    expect(find.text('شاباش! بالکل درست جواب'), findsOneWidget);
    await _tap(tester, _nextButton());

    // Question 3: right; the button says "ختم کریں".
    expect(find.text(_q3), findsOneWidget);
    expect(find.text('۳ / ۳'), findsOneWidget);
    expect(find.text('ختم کریں'), findsOneWidget);
    await _tap(tester, find.text(_right[2]));
    await _tap(tester, _nextButton());

    expect(find.byType(QuizCompleteDialog), findsOneWidget);
    expect(find.text('۲ / ۳ درست جوابات'), findsOneWidget);
    expect(find.text('یہ نتیجہ محفوظ نہیں ہو سکا'), findsNothing);
    var story = history.find(childId, 'g1')!;
    expect(story.quizAttempts, hasLength(1));
    expect(story.quizAttempts.single.correctFirstTry, 2);
    expect(story.quizAttempts.single.totalQuestions, 3);
    expect(story.quizAttempts.single.questionSource, QuizQuestionSource.stored);
    expect(story.bookmarked, isTrue);

    // Back cannot close the result; "آگے بڑھیں" goes to Stories & Poems.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byType(QuizCompleteDialog), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('آگے بڑھیں'));
    expect(find.byType(StoriesHomeScreen), findsOneWidget);
    expect(find.byType(StoryReaderScreen), findsNothing);
    expect(find.byType(StoryQuizScreen), findsNothing);

    // Read it again: a new attempt, fresh state, all right = 3 / 3.
    await _tap(tester, find.text('طوطے کا پیلا سفر'));
    await _readAndStartTest(tester, narrators, 2);
    expect(find.text('۱ / ۳'), findsOneWidget);
    expect(find.text('شاباش! بالکل درست جواب'), findsNothing);
    expect(find.text('دوبارہ کوشش کریں!'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await _tap(tester, find.text(_right[i]));
      await _tap(tester, _nextButton());
    }
    expect(find.text('۳ / ۳ درست جوابات'), findsOneWidget);
    story = history.find(childId, 'g1')!;
    expect([for (final a in story.quizAttempts) a.correctFirstTry], [2, 3]);
    expect(history.storiesFor(childId), hasLength(1));
  });

  testWidgets('every attempt asks the question source again', (tester) async {
    final history = StoryHistory();
    final source = _FakeQuizSource();
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: source),
    );
    await history.recordCreated(_story(childId: session.selectedChild!.id));
    await _openQuiz(tester, 'g1');
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    await _openQuiz(tester, 'g1');
    expect(source.requests, ['g1', 'g1']);
  });

  testWidgets('loading, then leaving before the questions arrive: the late '
      'answer changes nothing and nothing is saved', (tester) async {
    final history = StoryHistory();
    final source = _FakeQuizSource()..pending = Completer<List<QuizQuestion>>();
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: source),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId));
    await _openQuiz(tester, 'g1', loading: true);
    expect(find.text('سوال تیار ہو رہے ہیں...'), findsOneWidget);
    expect(find.text('۱ / ۳'), findsNothing);
    await tester.tap(find.bySemanticsLabel('واپس جائیں'));
    await _settle(tester);
    expect(find.byType(StoryQuizScreen), findsNothing);
    source.pending!.complete(_abc);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(StoryQuizScreen), findsNothing);
    expect(history.find(childId, 'g1')!.quizAttempts, isEmpty);
  });

  testWidgets('a failed or malformed question set shows a friendly retry; '
      'retry asks again', (tester) async {
    final history = StoryHistory();
    final source = _FakeQuizSource()
      ..error = const StoryQuizUnavailable('offline');
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: source),
    );
    await history.recordCreated(_story(childId: session.selectedChild!.id));
    await _openQuiz(tester, 'g1');
    const sorry = 'ابھی ٹیسٹ تیار نہیں ہو سکا۔ تھوڑی دیر بعد کوشش کریں!';
    expect(find.text(sorry), findsOneWidget);
    // The card keeps its own height instead of filling the screen.
    expect(
      tester.getSize(find.byType(StoriesMessageCard)).height,
      lessThan(400),
    );

    source
      ..error = null
      ..questions = _abc.take(2).toList(); // malformed: two questions
    await _tap(tester, find.bySemanticsLabel('دوبارہ کوشش کریں'));
    expect(find.text(sorry), findsOneWidget);
    expect(find.text('پہلا سوال؟'), findsNothing);

    source.questions = _abc;
    await _tap(tester, find.bySemanticsLabel('دوبارہ کوشش کریں'));
    expect(find.text('پہلا سوال؟'), findsOneWidget);
    expect(source.requests, hasLength(3));
  });

  testWidgets('leaving mid-quiz saves nothing; reopening starts fresh', (
    tester,
  ) async {
    final history = StoryHistory();
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: _FakeQuizSource()),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId));
    await _openQuiz(tester, 'g1');
    await _tap(tester, find.text('کیلا')); // wrong on question 1
    await _tap(tester, find.text('سیب'));
    await _tap(tester, _nextButton());
    expect(find.text('۲ / ۳'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(history.find(childId, 'g1')!.quizAttempts, isEmpty);

    await _openQuiz(tester, 'g1');
    expect(find.text('۱ / ۳'), findsOneWidget);
    expect(find.text('دوبارہ کوشش کریں!'), findsNothing);
    for (final answer in ['سیب', 'کیلا', 'آم']) {
      await _tap(tester, find.text(answer));
      await _tap(tester, _nextButton());
    }
    expect(find.text('۳ / ۳ درست جوابات'), findsOneWidget);
  });

  testWidgets('a double tap on "ختم کریں" saves one attempt and shows one '
      'pop-up, with valid route semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    final history = StoryHistory();
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: _FakeQuizSource()),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId));
    await _openQuiz(tester, 'g1');
    await _tap(tester, find.text('سیب'));
    await _tap(tester, _nextButton());
    await _tap(tester, find.text('کیلا'));
    await _tap(tester, _nextButton());
    await _tap(tester, find.text('آم'));
    await tester.tap(_nextButton());
    await tester.tap(_nextButton(), warnIfMissed: false);
    await _settle(tester);
    expect(find.byType(QuizCompleteDialog), findsOneWidget);
    expect(history.find(childId, 'g1')!.quizAttempts, hasLength(1));
    // The pop-up names its route (scopesRoute + namesRoute) after its title.
    final dialog = tester.getSemantics(
      find
          .ancestor(
            of: find.text('شاباش! بہت خوب'),
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.scopesRoute == true,
            ),
          )
          .first,
    );
    expect(dialog.label, 'شاباش! بہت خوب');
    expect(dialog.flagsCollection.scopesRoute, isTrue);
    expect(dialog.flagsCollection.namesRoute, isTrue);
    expect(find.bySemanticsLabel('3 میں سے 3 ستارے'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('a result that could not be saved says so', (tester) async {
    final history = StoryHistory(persist: _FailingPrefs());
    final session = await _launch(
      tester,
      stories: _services(history, quizSource: _FakeQuizSource()),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId));
    await _openQuiz(tester, 'g1');
    for (final answer in ['سیب', 'کیلا', 'آم']) {
      await _tap(tester, find.text(answer));
      await _tap(tester, _nextButton());
    }
    expect(find.text('۳ / ۳ درست جوابات'), findsOneWidget);
    expect(find.text('یہ نتیجہ محفوظ نہیں ہو سکا'), findsOneWidget);
    expect(history.find(childId, 'g1')!.quizAttempts, isEmpty);
  });

  testWidgets('another child\'s story id opens nothing for this child', (
    tester,
  ) async {
    final history = StoryHistory();
    final source = _FakeQuizSource();
    await _launch(tester, stories: _services(history, quizSource: source));
    await history.recordCreated(_story(childId: 'someone-else'));
    await _openQuiz(tester, 'g1');
    expect(find.text('یہ کہانی نہیں مل سکی'), findsOneWidget);
    expect(source.requests, isEmpty);
  });

  testWidgets('narration: reader → quiz speaker → back to reader; each '
      'narrator is disposed only when its own screen closes', (tester) async {
    final history = StoryHistory();
    final narrators = <_FakeNarrator>[];
    final session = await _launch(
      tester,
      stories: _services(
        history,
        quizSource: _FakeQuizSource(),
        narrators: narrators,
      ),
    );
    await history.recordCreated(_story(childId: session.selectedChild!.id));
    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('طوطے کا پیلا سفر'));
    await _readAndStartTest(tester, narrators, 2);
    final reader = narrators.single;

    await _tap(tester, find.bySemanticsLabel('سوال سنیں'));
    expect(narrators, hasLength(2), reason: 'quiz narrator made on demand');
    final quiz = narrators.last;
    expect(find.text('سوال پڑھا جا رہا ہے...'), findsOneWidget);
    quiz.finish();
    await _settle(tester);
    expect(find.text('سوال پڑھا جا رہا ہے...'), findsNothing);

    // Speak again, then pick an answer: the reading stops.
    await _tap(tester, find.bySemanticsLabel('سوال سنیں'));
    await _tap(tester, find.text('سیب'));
    expect(find.text('شاباش! بالکل درست جواب'), findsOneWidget);

    // Speak again and leave while it is reading.
    await _tap(tester, find.bySemanticsLabel('سوال سنیں'));
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(quiz.disposed, isTrue);
    expect(reader.disposed, isFalse);
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Replaying the story still uses the reader's narrator.
    await _tap(tester, find.bySemanticsLabel('کہانی دوبارہ سنیں'));
    expect(narrators, hasLength(2));
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(reader.disposed, isTrue);
  });

  testWidgets('with sound off the speaker says so and makes no narrator', (
    tester,
  ) async {
    final history = StoryHistory();
    final narrators = <_FakeNarrator>[];
    final session = await _launch(
      tester,
      soundOn: false,
      stories: _services(
        history,
        quizSource: _FakeQuizSource(),
        narrators: narrators,
      ),
    );
    await history.recordCreated(_story(childId: session.selectedChild!.id));
    await _openQuiz(tester, 'g1');
    await _tap(tester, find.bySemanticsLabel('سوال سنیں'));
    expect(find.text('آواز بند ہے'), findsOneWidget);
    expect(narrators, isEmpty);
  });

  const longPrompt =
      'جب ننھا طوطا پیلے باغ سے واپس اپنے گھونسلے کی طرف اُڑ رہا تھا تو راستے '
      'میں اُس نے کون کون سی چیزیں دیکھیں اور اُس کا سب سے اچھا دوست کون تھا؟';
  final longSet = [
    for (var i = 0; i < 3; i++)
      QuizQuestion(
        prompt: '$longPrompt ${i + 1}',
        options: [
          for (var k = 0; k < 4; k++)
            'ایک بہت لمبا جواب جو دو سطروں تک جاتا ہے اور پھر بھی ختم نہیں ہوتا $k',
        ],
        correctIndex: i,
      ),
  ];
  for (final size in const [Size(360, 640), Size(390, 844), Size(800, 1280)]) {
    testWidgets(
      'quiz and result fit at ${size.width.toInt()}x${size.height.toInt()} '
      'with long Urdu questions and answers',
      (tester) async {
        final history = StoryHistory();
        final session = await _launch(
          tester,
          logicalSize: size,
          stories: _services(history, quizSource: _FakeQuizSource(longSet)),
        );
        await history.recordCreated(_story(childId: session.selectedChild!.id));
        await _openQuiz(tester, 'g1');
        expect(tester.takeException(), isNull, reason: 'question 1');
        for (var i = 0; i < 3; i++) {
          // A wrong pick first, so the feedback line is shown too.
          await _tap(
            tester,
            find.textContaining('ختم نہیں ہوتا ${(i + 1) % 4}'),
          );
          expect(tester.takeException(), isNull);
          await _tap(tester, find.textContaining('ختم نہیں ہوتا $i'));
          await _tap(tester, _nextButton());
          expect(tester.takeException(), isNull);
        }
        expect(find.byType(QuizCompleteDialog), findsOneWidget);
        expect(find.text('۰ / ۳ درست جوابات'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'result pop-up');
      },
    );
  }
}
