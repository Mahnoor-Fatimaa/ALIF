// Module 6 (Stories & Poems), Phase 3: Create AI Story, Generating, the
// stored-story fallback (FR28.1), the reader with narration, the Story
// Completed pop-up and the per-child story history.

import 'dart:async';
import 'dart:convert';

import 'package:alif/app.dart';
import 'package:alif/models/stories/generated_story.dart';
import 'package:alif/models/stories/story_options.dart';
import 'package:alif/models/stories/story_quiz.dart';
import 'package:alif/models/stories/story_request.dart';
import 'package:alif/models/stories/story_video.dart';
import 'package:alif/screens/stories/create_story_screen.dart';
import 'package:alif/screens/stories/generating_story_screen.dart';
import 'package:alif/screens/stories/story_quiz_screen.dart';
import 'package:alif/screens/stories/story_reader_controller.dart';
import 'package:alif/screens/stories/story_reader_screen.dart';
import 'package:alif/screens/stories/widgets/story_complete_dialog.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/services/stories/narrator.dart';
import 'package:alif/services/stories/stories_scope.dart';
import 'package:alif/services/stories/stored_stories.dart';
import 'package:alif/services/stories/story_generator.dart';
import 'package:alif/services/stories/story_history.dart';
import 'package:alif/services/stories/story_library.dart';
import 'package:alif/services/stories/story_quiz_source.dart';
import 'package:alif/state/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Fakes ───────────────────────────────────────────────────────────────

class _EmptyLibrary implements StoryLibrary {
  @override
  Future<List<StoryVideo>> loadAll() async => const [];
}

/// A generator the test answers by hand.
class _ManualGenerator implements StoryGenerator {
  final requests = <StoryRequest>[];
  final _pending = <Completer<StoryDraft>>[];

  @override
  Future<StoryDraft> generate(StoryRequest request) {
    requests.add(request);
    final c = Completer<StoryDraft>();
    _pending.add(c);
    return c.future;
  }

  void succeed(StoryDraft draft) => _pending.removeAt(0).complete(draft);
  void fail(Object error) => _pending.removeAt(0).completeError(error);
}

class _ThrowingGenerator implements StoryGenerator {
  _ThrowingGenerator(this.error);
  final Object error;

  @override
  Future<StoryDraft> generate(StoryRequest request) async => throw error;
}

class _DraftGenerator implements StoryGenerator {
  _DraftGenerator(this.draft);
  final StoryDraft draft;

  @override
  Future<StoryDraft> generate(StoryRequest request) async => draft;
}

/// The stored catalog, optionally broken.
class _Catalog implements StoredStoryCatalog {
  _Catalog({this.broken = false});
  bool broken;

  static final story = StoredStory(
    id: 'stored-1',
    title: 'طوطے کا پیلا سفر',
    options: StoryOptions.defaults,
    scenes: const [
      StoryScene(text: 'پہلا منظر'),
      StoryScene(text: 'دوسرا منظر'),
      StoryScene(text: 'تیسرا منظر'),
      StoryScene(text: 'چوتھا منظر'),
    ],
    questions: const [
      QuizQuestion(prompt: 'سوال ۱', options: ['ا', 'ب'], correctIndex: 0),
      QuizQuestion(prompt: 'سوال ۲', options: ['ا', 'ب'], correctIndex: 1),
      QuizQuestion(prompt: 'سوال ۳', options: ['ا', 'ب'], correctIndex: 0),
    ],
  );

  @override
  Future<StoredStory> fallbackFor(StoryRequest request) async {
    if (broken) throw StateError('stored stories missing');
    return story;
  }

  @override
  Future<StoredStory?> byId(String id) async => id == story.id ? story : null;
}

/// A narrator whose utterances the test finishes by hand.
class _FakeNarrator implements Narrator {
  _FakeNarrator({this.voice = true});
  final bool voice;
  final spoken = <String>[];
  Completer<NarrationEnd>? _current;
  int stops = 0;
  bool disposed = false;

  bool get speaking => _current != null;

  @override
  Future<bool> prepare() async => voice;

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) {
    _end(NarrationEnd.stopped);
    spoken.add(text);
    final c = _current = Completer<NarrationEnd>();
    return c.future;
  }

  void finish() => _end(NarrationEnd.finished);
  void fail() => _end(NarrationEnd.failed);

  void _end(NarrationEnd end) {
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(end);
  }

  @override
  Future<void> stop() async {
    stops++;
    _end(NarrationEnd.stopped);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await stop();
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────

const _request = StoryRequest(
  childId: 'kid1',
  childName: 'Sarah',
  options: StoryOptions(
    character: StoryCharacter.fox,
    color: StoryColor.blue,
    theme: StoryTheme.bedtime,
  ),
);

GeneratedStory _story({
  String id = 'g1',
  String childId = 'kid1',
  String title = 'لومڑی کی رات',
  List<String> scenes = const ['ایک', 'دو', 'تین'],
  StorySource source = StorySource.ai,
  String? storedStoryId,
}) {
  final now = DateTime(2026, 12, 11, 10);
  return GeneratedStory(
    id: id,
    childId: childId,
    title: title,
    scenes: [for (final s in scenes) StoryScene(text: s)],
    source: source,
    requested: _request.options,
    contentOptions: _request.options,
    storedStoryId: storedStoryId,
    createdAt: now,
    lastRequestedAt: now,
  );
}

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
      // Silent (no real audio), but with sound "on" so the reader narrates.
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

Future<void> _openCreate(WidgetTester tester) async {
  await _tap(tester, find.text('Stories'));
  await _tap(tester, find.bySemanticsLabel('Create AI Story'));
  expect(find.byType(CreateStoryScreen), findsOneWidget);
}

Finder _summary(String part) => find.byWidgetPredicate(
  (w) => w is RichText && w.text.toPlainText().contains(part),
);

void main() {
  // ── Generation service (FR16.3, FR28.1, PER-4) ────────────────────────
  group('StoryGenerationService', () {
    StoryGenerationService service(
      StoryGenerator g,
      StoryHistory h, {
      _Catalog? catalog,
      Duration timeout = const Duration(seconds: 20),
    }) => StoryGenerationService(
      generator: g,
      stored: catalog ?? _Catalog(),
      history: h,
      timeout: timeout,
    );

    test('backend unavailable → stored fallback, labelled and saved', () async {
      final history = StoryHistory();
      final story = await service(
        const BackendStoryGenerator(),
        history,
      ).create(_request);
      expect(story.source, StorySource.storedFallback);
      expect(story.isAi, isFalse);
      expect(story.fallbackReason, FallbackReason.backendUnavailable);
      expect(story.storedStoryId, 'stored-1');
      expect(story.title, 'طوطے کا پیلا سفر');
      // The request is kept apart from what the stored story is about.
      expect(story.requested, _request.options);
      expect(story.contentOptions, StoryOptions.defaults);
      expect(story.matchesRequest, isFalse);
      expect(history.storiesFor('kid1').single.id, story.id);
    });

    test('a valid AI draft is saved as an AI story for the request', () async {
      final history = StoryHistory();
      final story = await service(
        _DraftGenerator(
          const StoryDraft(
            title: 'نیلی رات',
            scenes: [
              StoryScene(text: 'ایک'),
              StoryScene(text: 'دو'),
            ],
          ),
        ),
        history,
      ).create(_request);
      expect(story.isAi, isTrue);
      expect(story.contentOptions, _request.options);
      expect(story.scenes, hasLength(2));
      expect(story.fallbackReason, isNull);
    });

    test('times out after the limit and ignores the late answer', () async {
      final history = StoryHistory();
      final generator = _ManualGenerator();
      final story = await service(
        generator,
        history,
        timeout: const Duration(milliseconds: 30),
      ).create(_request);
      expect(story.fallbackReason, FallbackReason.timeout);
      generator.succeed(
        const StoryDraft(
          title: 'دیر',
          scenes: [StoryScene(text: 'ایک')],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(history.storiesFor('kid1'), hasLength(1));
      expect(history.storiesFor('kid1').single.isAi, isFalse);
    });

    test('invalid drafts and errors fall back with the reason', () async {
      final invalid = await service(
        _DraftGenerator(const StoryDraft(title: '', scenes: [])),
        StoryHistory(),
      ).create(_request);
      expect(invalid.fallbackReason, FallbackReason.validationFailed);

      final failed = await service(
        _ThrowingGenerator(StateError('500')),
        StoryHistory(),
      ).create(_request);
      expect(failed.fallbackReason, FallbackReason.generationFailed);
    });

    test('a cancelled request saves nothing', () async {
      final history = StoryHistory();
      final generator = _ManualGenerator();
      final token = GenerationCancelToken();
      final result = service(
        generator,
        history,
      ).create(_request, cancel: token);
      token.cancel();
      generator.fail(const StoryServiceUnavailable('offline'));
      await expectLater(result, throwsA(isA<StoryGenerationCancelled>()));
      expect(history.storiesFor('kid1'), isEmpty);
    });

    test('fails when neither AI nor the stored story is available', () async {
      await expectLater(
        service(
          const BackendStoryGenerator(),
          StoryHistory(),
          catalog: _Catalog(broken: true),
        ).create(_request),
        throwsA(isA<StoryCreationFailed>()),
      );
    });

    test(
      'the stored story is not duplicated; bookmark and attempts survive',
      () async {
        final history = StoryHistory();
        final s = service(const BackendStoryGenerator(), history);
        final first = await s.create(_request);
        await history.setBookmarked('kid1', first.id, true);
        final attempt = QuizAttempt(
          takenAt: DateTime(2026, 12, 11),
          totalQuestions: 3,
          correctFirstTry: 2,
          questionSource: QuizQuestionSource.stored,
        );
        await history.addQuizAttempt('kid1', first.id, attempt);

        const again = StoryRequest(
          childId: 'kid1',
          childName: 'Sarah',
          options: StoryOptions.defaults,
        );
        final second = await s.create(again);
        expect(second.id, first.id);
        expect(history.storiesFor('kid1'), hasLength(1));
        expect(second.bookmarked, isTrue);
        expect(second.quizAttempts, hasLength(1));
        expect(second.requested, StoryOptions.defaults);
        expect(second.matchesRequest, isTrue);
      },
    );
  });

  // ── History persistence and isolation ─────────────────────────────────
  group('StoryHistory', () {
    test('persists per child, with bookmarks and every quiz attempt', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final history = StoryHistory(persist: prefs);
      await history.recordCreated(_story(id: 'a', childId: 'kid1'));
      await history.recordCreated(_story(id: 'b', childId: 'kid2'));
      await history.setBookmarked('kid1', 'a', true);
      for (final score in [1, 3]) {
        await history.addQuizAttempt(
          'kid1',
          'a',
          QuizAttempt(
            takenAt: DateTime(2026, 12, 11, score),
            totalQuestions: 3,
            correctFirstTry: score,
            questionSource: QuizQuestionSource.ai,
          ),
        );
      }

      final reloaded = StoryHistory(persist: prefs);
      final kid1 = reloaded.storiesFor('kid1');
      expect(kid1.map((s) => s.id), ['a']);
      expect(kid1.single.bookmarked, isTrue);
      expect(kid1.single.quizAttempts.map((a) => a.correctFirstTry), [1, 3]);
      expect(kid1.single.scenes.map((s) => s.text), ['ایک', 'دو', 'تین']);
      expect(reloaded.storiesFor('kid2').map((s) => s.id), ['b']);
      expect(reloaded.find('kid2', 'a'), isNull);
    });

    test('newest request first; corrupt data starts empty', () async {
      SharedPreferences.setMockInitialValues({
        'storyHistory_kid1': '{not json',
      });
      final prefs = await SharedPreferences.getInstance();
      final history = StoryHistory(persist: prefs);
      expect(history.storiesFor('kid1'), isEmpty);
      final old = _story(id: 'old');
      await history.recordCreated(old);
      await history.recordCreated(
        _story(id: 'new').copyWith(lastRequestedAt: DateTime(2026, 12, 12)),
      );
      expect(history.storiesFor('kid1').map((s) => s.id), ['new', 'old']);
      expect(jsonDecode(prefs.getString('storyHistory_kid1')!), hasLength(2));
    });
  });

  // ── Quiz source: fresh questions per attempt ──────────────────────────
  group('StoryQuizSource', () {
    test('stored stories get their questions on every attempt', () async {
      final source = DefaultStoryQuizSource(stored: _Catalog());
      final story = _story(
        source: StorySource.storedFallback,
        storedStoryId: 'stored-1',
      );
      final first = await source.questionsFor(story);
      final second = await source.questionsFor(story);
      expect(first, hasLength(3));
      expect(identical(first, second), isFalse);
      expect(source.sourceFor(story), QuizQuestionSource.stored);
    });

    test(
      'AI stories ask the (pending) backend instead of a fixed quiz',
      () async {
        final source = DefaultStoryQuizSource(stored: _Catalog());
        final story = _story();
        expect(source.sourceFor(story), QuizQuestionSource.ai);
        await expectLater(
          source.questionsFor(story),
          throwsA(isA<StoryQuizUnavailable>()),
        );
      },
    );
  });

  testWidgets('the bundled stored story is the Stitch reader story', (
    tester,
  ) async {
    late StoredStory story;
    await tester.runAsync(() async {
      story = await AssetStoredStoryCatalog().fallbackFor(_request);
    });
    expect(story.title, 'طوطے کا پیلا سفر');
    expect(story.scenes, hasLength(4));
    expect(story.scenes.first.text, startsWith('ایک دن ننھا ہرا طوطا'));
    expect(story.questions, hasLength(3));
    expect(
      story.questions[1].options[story.questions[1].correctIndex],
      'خرگوش',
    );
  });

  // ── Reader controller ─────────────────────────────────────────────────
  group('StoryReaderController', () {
    test('narrates scene by scene and completes only after the last', () async {
      final narrator = _FakeNarrator();
      final reader = StoryReaderController(
        scenes: const ['۱', '۲', '۳'],
        narrator: narrator,
        soundOn: true,
      );
      await reader.start();
      expect(reader.mode, ReadingMode.voice);
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(Duration.zero);
        expect(reader.scene, i);
        expect(reader.completed, isFalse);
        narrator.finish();
      }
      await Future<void>.delayed(Duration.zero);
      expect(reader.completed, isTrue);
      expect(reader.completions, 1);
      expect(reader.progress, 1);
      expect(narrator.spoken, ['۱', '۲', '۳']);

      // Playing it again counts a second completion.
      reader.togglePlay();
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(Duration.zero);
        narrator.finish();
      }
      await Future<void>.delayed(Duration.zero);
      expect(reader.completions, 2);
      reader.dispose();
      expect(narrator.disposed, isTrue);
    });

    test(
      'skipping cannot complete the story; next is off on the last scene',
      () async {
        final narrator = _FakeNarrator();
        final reader = StoryReaderController(
          scenes: const ['۱', '۲'],
          narrator: narrator,
          soundOn: true,
        );
        await reader.start();
        reader.next();
        await Future<void>.delayed(Duration.zero);
        expect(reader.scene, 1);
        expect(reader.canGoForward, isFalse);
        reader.next();
        expect(reader.completed, isFalse);
        reader.previous();
        await Future<void>.delayed(Duration.zero);
        expect(reader.scene, 0);
        reader.dispose();
      },
    );

    test(
      'pause stops the voice; play repeats the scene from its start',
      () async {
        final narrator = _FakeNarrator();
        final reader = StoryReaderController(
          scenes: const ['۱', '۲'],
          narrator: narrator,
          soundOn: true,
        );
        await reader.start();
        await Future<void>.delayed(Duration.zero);
        reader.togglePlay();
        expect(reader.playing, isFalse);
        expect(narrator.speaking, isFalse);
        reader.togglePlay();
        await Future<void>.delayed(Duration.zero);
        expect(reader.playing, isTrue);
        expect(narrator.spoken, ['۱', '۱']);
        reader.dispose();
      },
    );

    test('no Urdu voice, a failing voice or mute → reading timer', () async {
      const fast = Duration(milliseconds: 20);
      final noVoice = StoryReaderController(
        scenes: const ['۱', '۲'],
        narrator: _FakeNarrator(voice: false),
        soundOn: true,
        readingTime: (_) => fast,
      );
      await noVoice.start();
      expect(noVoice.mode, ReadingMode.readingTimer);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(noVoice.completed, isTrue);
      noVoice.dispose();

      final narrator = _FakeNarrator();
      final failing = StoryReaderController(
        scenes: const ['۱'],
        narrator: narrator,
        soundOn: true,
        readingTime: (_) => fast,
      );
      await failing.start();
      await Future<void>.delayed(Duration.zero);
      narrator.fail();
      await Future<void>.delayed(Duration.zero);
      expect(failing.mode, ReadingMode.readingTimer);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(failing.completed, isTrue);
      failing.dispose();

      final quiet = _FakeNarrator();
      final muted = StoryReaderController(
        scenes: const ['۱'],
        narrator: quiet,
        soundOn: false,
        readingTime: (_) => fast,
      );
      await muted.start();
      expect(muted.mode, ReadingMode.muted);
      expect(quiet.spoken, isEmpty);
      muted.dispose();
    });
  });

  // ── Screens ───────────────────────────────────────────────────────────
  testWidgets('Create AI Story: design defaults, single selection, summary', (
    tester,
  ) async {
    await _launch(
      tester,
      stories: StoriesServices.ephemeral(library: _EmptyLibrary()),
    );
    await _openCreate(tester);

    expect(_summary('کردار: طوطا'), findsOneWidget);
    expect(_summary('رنگ: پیلا'), findsOneWidget);
    expect(_summary('موضوع: سفر'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('طوطا, Parrot')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('خرگوش, Rabbit')),
      isSemantics(isSelected: false),
    );

    await _tap(tester, find.bySemanticsLabel('خرگوش, Rabbit'));
    await _tap(tester, find.bySemanticsLabel('نیلا, Blue'));
    await _tap(tester, find.bySemanticsLabel('رات, Bedtime'));
    expect(_summary('کردار: خرگوش'), findsOneWidget);
    expect(_summary('رنگ: نیلا'), findsOneWidget);
    expect(_summary('موضوع: رات'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('طوطا, Parrot')),
      isSemantics(isSelected: false),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('خرگوش, Rabbit')),
      isSemantics(isSelected: true),
    );
  });

  testWidgets(
    'Generate sends one request; fallback opens the labelled reader',
    (tester) async {
      final generator = _ManualGenerator();
      final history = StoryHistory();
      final session = await _launch(
        tester,
        stories: StoriesServices.ephemeral(
          library: _EmptyLibrary(),
          generator: generator,
          storedStories: _Catalog(),
          history: history,
          newNarrator: _FakeNarrator.new,
        ),
      );
      await _openCreate(tester);
      await _tap(tester, find.bySemanticsLabel('لومڑی, Fox'));
      await _tap(tester, find.bySemanticsLabel('لال, Red'));
      await _tap(tester, find.bySemanticsLabel('دوستی, Friendship'));

      final generate = find.bySemanticsLabel('Generate AI Story');
      await tester.ensureVisible(generate);
      await tester.tap(generate);
      await tester.tap(generate, warnIfMissed: false); // a quick second tap
      await _settle(tester);

      expect(find.byType(GeneratingStoryScreen), findsOneWidget);
      expect(find.text('آپ کی کہانی بن رہی ہے!'), findsOneWidget);
      expect(generator.requests, hasLength(1));
      final request = generator.requests.single;
      final child = session.selectedChild!;
      expect(request.childId, child.id);
      expect(request.childName, child.name);
      expect(
        request.options,
        const StoryOptions(
          character: StoryCharacter.fox,
          color: StoryColor.red,
          theme: StoryTheme.friendship,
        ),
      );
      expect(request.toJson()['character'], 'fox');

      generator.fail(const StoryServiceUnavailable('offline'));
      await _settle(tester);
      expect(find.byType(GeneratingStoryScreen), findsNothing);
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(find.text('طوطے کا پیلا سفر'), findsOneWidget);
      expect(find.text('تیار کہانی'), findsOneWidget);
      expect(find.textContaining('آپ کی پسند کے بجائے'), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
      expect(find.byType(StoryCompleteDialog), findsNothing);
      expect(
        history.storiesFor(child.id).single.requested.character,
        StoryCharacter.fox,
      );

      // Back returns to Create with the selections kept.
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(find.byType(CreateStoryScreen), findsOneWidget);
      expect(_summary('کردار: لومڑی'), findsOneWidget);
      expect(_summary('رنگ: لال'), findsOneWidget);
    },
  );

  testWidgets('Back on Generating cancels; the late result is ignored', (
    tester,
  ) async {
    final generator = _ManualGenerator();
    final history = StoryHistory();
    final session = await _launch(
      tester,
      stories: StoriesServices.ephemeral(
        library: _EmptyLibrary(),
        generator: generator,
        storedStories: _Catalog(),
        history: history,
      ),
    );
    await _openCreate(tester);
    await _tap(tester, find.bySemanticsLabel('Generate AI Story'));
    expect(find.byType(GeneratingStoryScreen), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Back to Create AI Story'));
    expect(find.byType(CreateStoryScreen), findsOneWidget);
    generator.succeed(
      const StoryDraft(
        title: 'دیر',
        scenes: [StoryScene(text: 'ایک')],
      ),
    );
    await _settle(tester);
    expect(find.byType(CreateStoryScreen), findsOneWidget);
    expect(find.byType(StoryReaderScreen), findsNothing);
    expect(history.storiesFor(session.selectedChild!.id), isEmpty);
  });

  testWidgets('when no story can be provided, Retry tries again', (
    tester,
  ) async {
    final catalog = _Catalog(broken: true);
    await _launch(
      tester,
      stories: StoriesServices.ephemeral(
        library: _EmptyLibrary(),
        storedStories: catalog,
        newNarrator: _FakeNarrator.new,
      ),
    );
    await _openCreate(tester);
    await _tap(tester, find.bySemanticsLabel('Generate AI Story'));
    expect(find.text('کہانی ابھی نہیں بن سکی'), findsOneWidget);
    expect(find.byType(StoryReaderScreen), findsNothing);

    catalog.broken = false;
    await _tap(tester, find.bySemanticsLabel('دوبارہ کوشش کریں'));
    expect(find.byType(StoryReaderScreen), findsOneWidget);
  });

  testWidgets(
    'the reader completes after the last scene and shows the pop-up once',
    (tester) async {
      final narrators = <_FakeNarrator>[];
      final history = StoryHistory();
      final session = await _launch(
        tester,
        stories: StoriesServices.ephemeral(
          library: _EmptyLibrary(),
          history: history,
          newNarrator: () => _FakeNarrator()..let(narrators.add),
        ),
      );
      final childId = session.selectedChild!.id;
      await history.recordCreated(
        _story(childId: childId, scenes: const ['ایک', 'دو', 'تین']),
      );

      await _tap(tester, find.text('Stories'));
      expect(find.text('AI Story · 3 scenes'), findsOneWidget);
      await _tap(tester, find.text('لومڑی کی رات'));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(find.text('تیار کہانی'), findsNothing); // an AI story
      final narrator = narrators.single;

      for (var i = 0; i < 3; i++) {
        expect(find.text('${i + 1} / 3'), findsOneWidget);
        expect(find.byType(StoryCompleteDialog), findsNothing);
        narrator.finish();
        await _settle(tester);
      }
      expect(find.byType(StoryCompleteDialog), findsOneWidget);
      expect(find.text('شاباش! کہانی مکمل ہو گئی'), findsOneWidget);

      // Back does not dismiss it; Start Test does (quiz arrives in Phase 5).
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.byType(StoryCompleteDialog), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('ٹیسٹ شروع کریں'));
      expect(find.byType(StoryCompleteDialog), findsNothing);
      // Phase 5: Start Test opens the quiz on this story. An AI story's
      // questions come from the AI backend, which is pending, so the quiz
      // says it is not ready; Back returns to the reader.
      expect(
        tester.widget<StoryQuizScreen>(find.byType(StoryQuizScreen)).storyId,
        'g1',
      );
      expect(
        find.text('ابھی ٹیسٹ تیار نہیں ہو سکا۔ تھوڑی دیر بعد کوشش کریں!'),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(find.byType(StoryQuizScreen), findsNothing);
      expect(find.byType(StoryReaderScreen), findsOneWidget);

      // Completing again offers the pop-up again.
      await _tap(tester, find.bySemanticsLabel('کہانی دوبارہ سنیں'));
      for (var i = 0; i < 3; i++) {
        narrator.finish();
        await _settle(tester);
      }
      expect(find.byType(StoryCompleteDialog), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('ٹیسٹ شروع کریں'));
      expect(find.byType(StoryQuizScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(find.byType(StoryReaderScreen), findsOneWidget);

      // Leaving stops and disposes the narrator.
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(narrator.disposed, isTrue);
    },
  );

  testWidgets('with sound off the reader says so and does not narrate', (
    tester,
  ) async {
    final narrators = <_FakeNarrator>[];
    final history = StoryHistory();
    final session = await _launch(
      tester,
      soundOn: false,
      stories: StoriesServices.ephemeral(
        library: _EmptyLibrary(),
        history: history,
        newNarrator: () => _FakeNarrator()..let(narrators.add),
      ),
    );
    await history.recordCreated(_story(childId: session.selectedChild!.id));
    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('لومڑی کی رات'));
    expect(find.text('آواز بند ہے، خود پڑھیں'), findsOneWidget);
    expect(narrators.single.spoken, isEmpty);
    // Leave before the reading timer finishes; nothing may fire later.
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
  });

  testWidgets('bookmark is saved on the story in the child history', (
    tester,
  ) async {
    final history = StoryHistory();
    final session = await _launch(
      tester,
      stories: StoriesServices.ephemeral(
        library: _EmptyLibrary(),
        history: history,
        newNarrator: _FakeNarrator.new,
      ),
    );
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId));
    await _tap(tester, find.text('Stories'));
    await _tap(tester, find.text('لومڑی کی رات'));
    expect(
      tester.getSemantics(find.bySemanticsLabel('کہانی محفوظ کریں')),
      isSemantics(isToggled: false),
    );
    await _tap(tester, find.bySemanticsLabel('کہانی محفوظ کریں'));
    expect(history.find(childId, 'g1')!.bookmarked, isTrue);
    expect(
      tester.getSemantics(find.bySemanticsLabel('کہانی محفوظ کریں')),
      isSemantics(isToggled: true),
    );
  });

  for (final size in const [Size(360, 640), Size(800, 1280)]) {
    testWidgets(
      'Create, Generating and Reader fit at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        final generator = _ManualGenerator();
        await _launch(
          tester,
          logicalSize: size,
          stories: StoriesServices.ephemeral(
            library: _EmptyLibrary(),
            generator: generator,
            newNarrator: _FakeNarrator.new,
          ),
        );
        await _openCreate(tester);
        expect(tester.takeException(), isNull, reason: 'Create AI Story');
        await _tap(tester, find.bySemanticsLabel('Generate AI Story'));
        expect(tester.takeException(), isNull, reason: 'Generating');
        // A long AI story stresses the title, text card and controls.
        generator.succeed(
          StoryDraft(
            title:
                'ایک بہت لمبے نام والی کہانی جس کا نام ختم ہی نہیں ہوتا اور چلتا رہتا ہے',
            scenes: [
              StoryScene(
                text: List.filled(12, 'ننھا طوطا باغ میں اُڑتا رہا۔').join(' '),
              ),
              const StoryScene(text: 'دو'),
            ],
          ),
        );
        await _settle(tester);
        expect(find.byType(StoryReaderScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Reader');
      },
    );
  }
}

extension<T> on T {
  T let(void Function(T) f) {
    f(this);
    return this;
  }
}
