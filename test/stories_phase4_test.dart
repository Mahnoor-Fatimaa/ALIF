// Module 6 (Stories & Poems), Phase 4: My Stories (the child's created
// story history, Stitch `alif_ai_story_history`).

import 'dart:async';

import 'package:alif/app.dart';
import 'package:alif/models/stories/generated_story.dart';
import 'package:alif/models/stories/story_options.dart';
import 'package:alif/models/stories/story_quiz.dart';
import 'package:alif/models/stories/story_video.dart';
import 'package:alif/screens/home/kids_home_screen.dart';
import 'package:alif/screens/stories/create_story_screen.dart';
import 'package:alif/screens/stories/stories_home_screen.dart';
import 'package:alif/screens/stories/story_history_screen.dart';
import 'package:alif/screens/stories/story_quiz_screen.dart';
import 'package:alif/screens/stories/story_reader_screen.dart';
import 'package:alif/screens/stories/widgets/story_cards.dart';
import 'package:alif/screens/stories/widgets/story_complete_dialog.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/services/stories/narrator.dart';
import 'package:alif/services/stories/stories_scope.dart';
import 'package:alif/services/stories/story_history.dart';
import 'package:alif/services/stories/story_library.dart';
import 'package:alif/state/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Fakes ───────────────────────────────────────────────────────────────

class _EmptyLibrary implements StoryLibrary {
  @override
  Future<List<StoryVideo>> loadAll() async => const [];
}

/// A narrator whose utterances the test finishes by hand.
class _FakeNarrator implements Narrator {
  Completer<NarrationEnd>? _current;
  final spoken = <String>[];

  @override
  Future<bool> prepare() async => true;

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) {
    _end(NarrationEnd.stopped);
    spoken.add(text);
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

  @override
  Future<void> dispose() => stop();
}

// ── Helpers ─────────────────────────────────────────────────────────────

const _requested = StoryOptions(
  character: StoryCharacter.fox,
  color: StoryColor.blue,
  theme: StoryTheme.bedtime,
);

GeneratedStory _story({
  required String childId,
  String id = 'g1',
  String title = 'لومڑی کی رات',
  List<String> scenes = const ['ایک', 'دو', 'تین'],
  StorySource source = StorySource.ai,
  StoryOptions content = _requested,
  DateTime? at,
  bool bookmarked = false,
  List<QuizAttempt> attempts = const [],
  String? image,
}) {
  final when = at ?? DateTime.now();
  return GeneratedStory(
    id: id,
    childId: childId,
    title: title,
    scenes: [
      for (final (i, s) in scenes.indexed)
        StoryScene(text: s, image: i == 0 ? image : null),
    ],
    source: source,
    requested: _requested,
    contentOptions: content,
    storedStoryId: source == StorySource.storedFallback ? 'stored-1' : null,
    fallbackReason: source == StorySource.storedFallback
        ? FallbackReason.backendUnavailable
        : null,
    createdAt: when,
    lastRequestedAt: when,
    bookmarked: bookmarked,
    quizAttempts: attempts,
  );
}

final _attempt = QuizAttempt(
  takenAt: DateTime(2026, 12, 10, 9),
  totalQuestions: 3,
  correctFirstTry: 2,
  questionSource: QuizQuestionSource.stored,
);

Future<SessionController> _launch(
  WidgetTester tester, {
  required StoriesServices stories,
  Size logicalSize = const Size(390, 844),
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
      audio: AudioService.silent()..setSoundOn(true),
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

/// Kids Home → Stories & Poems → AI Stories Bank "See All".
Future<void> _openMyStories(WidgetTester tester) async {
  await _tap(tester, find.text('Stories'));
  expect(find.byType(StoriesHomeScreen), findsOneWidget);
  await _tap(tester, find.text('See All').last);
  expect(find.byType(StoryHistoryScreen), findsOneWidget);
}

StoriesServices _services(
  StoryHistory history, {
  List<_FakeNarrator>? narrators,
}) => StoriesServices.ephemeral(
  library: _EmptyLibrary(),
  history: history,
  newNarrator: () {
    final n = _FakeNarrator();
    narrators?.add(n);
    return n;
  },
);

void main() {
  group('urduRelativeDay', () {
    final now = DateTime(2026, 12, 11, 9);
    test('matches the Stitch wording for recent days', () {
      expect(urduRelativeDay(DateTime(2026, 12, 11, 0, 5), now), 'آج');
      expect(urduRelativeDay(DateTime(2026, 12, 10, 23), now), 'کل');
      expect(urduRelativeDay(DateTime(2026, 12, 9), now), '۲ دن پہلے');
      expect(urduRelativeDay(DateTime(2026, 12, 7), now), '۴ دن پہلے');
      expect(urduRelativeDay(DateTime(2026, 12, 4), now), 'ہفتہ پہلے');
    });
    test('counts weeks and months after that', () {
      expect(urduRelativeDay(DateTime(2026, 11, 20), now), '۳ ہفتے پہلے');
      expect(urduRelativeDay(DateTime(2026, 11, 1), now), 'مہینہ پہلے');
      expect(urduRelativeDay(DateTime(2026, 8, 1), now), '۴ مہینے پہلے');
    });
    test('a future date (clock change) reads as today', () {
      expect(urduRelativeDay(DateTime(2026, 12, 12), now), 'آج');
    });
  });

  group('StoryHistory (My Stories data)', () {
    test('stories, bookmarks and quiz attempts survive a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = StoryHistory(persist: prefs);
      await first.recordCreated(
        _story(childId: 'kid1', source: StorySource.storedFallback),
      );
      await first.setBookmarked('kid1', 'g1', true);
      await first.addQuizAttempt('kid1', 'g1', _attempt);
      await first.addQuizAttempt('kid1', 'g1', _attempt);

      final restarted = StoryHistory(persist: prefs);
      final story = restarted.find('kid1', 'g1')!;
      expect(story.bookmarked, isTrue);
      expect(story.source, StorySource.storedFallback);
      expect(story.quizAttempts, hasLength(2));
      expect(story.quizAttempts.first.correctFirstTry, 2);
      expect(restarted.storiesFor('kid2'), isEmpty);
    });

    test('making the stored fallback again keeps one entry, its creation '
        'date, bookmark and every quiz attempt', () async {
      final history = StoryHistory();
      final made = DateTime(2026, 12, 1);
      await history.recordCreated(
        _story(childId: 'kid1', source: StorySource.storedFallback, at: made),
      );
      await history.setBookmarked('kid1', 'g1', true);
      await history.addQuizAttempt('kid1', 'g1', _attempt);
      await history.recordCreated(
        _story(
          childId: 'kid1',
          id: 'g2',
          source: StorySource.storedFallback,
          at: DateTime(2026, 12, 11),
        ),
      );
      final stories = history.storiesFor('kid1');
      expect(stories, hasLength(1));
      expect(stories.single.id, 'g1');
      expect(stories.single.createdAt, made);
      expect(stories.single.lastRequestedAt, DateTime(2026, 12, 11));
      expect(stories.single.bookmarked, isTrue);
      expect(stories.single.quizAttempts, hasLength(1));
    });
  });

  testWidgets('See All opens My Stories; the empty state leads to Create', (
    tester,
  ) async {
    await _launch(tester, stories: _services(StoryHistory()));
    await _openMyStories(tester);
    expect(find.text('آپ کی کہانیاں'), findsOneWidget);
    expect(find.text('پرانی کہانیاں'), findsOneWidget);
    expect(
      find.text('ابھی آپ کی کوئی کہانی نہیں۔ اپنی پہلی کہانی بنائیں!'),
      findsOneWidget,
    );
    expect(find.byType(HistoryStoryCard), findsNothing);
    await _tap(tester, find.bySemanticsLabel('Create AI Story'));
    expect(find.byType(CreateStoryScreen), findsOneWidget);
  });

  testWidgets('shows only the selected child\'s real stories, newest first, '
      'with source, theme, day and bookmark', (tester) async {
    final history = StoryHistory();
    final session = await _launch(tester, stories: _services(history));
    final sarah = session.selectedChild!.id;
    final zara = session.childList.firstWhere((c) => c.name == 'Zara').id;
    final now = DateTime.now();
    await history.recordCreated(
      _story(
        childId: sarah,
        id: 'old',
        title: 'لومڑی کی رات',
        at: now.subtract(const Duration(days: 2)),
      ),
    );
    await history.recordCreated(
      _story(
        childId: sarah,
        id: 'new',
        title: 'طوطے کا پیلا سفر',
        source: StorySource.storedFallback,
        content: StoryOptions.defaults,
        bookmarked: true,
        at: now,
      ),
    );
    await history.recordCreated(
      _story(childId: zara, id: 'zara1', title: 'زارا کی کہانی'),
    );

    await _openMyStories(tester);
    final cards = tester
        .widgetList<HistoryStoryCard>(find.byType(HistoryStoryCard))
        .toList();
    expect([for (final c in cards) c.story.id], ['new', 'old']);
    expect(find.text('زارا کی کہانی'), findsNothing);

    // The stored fallback is labelled and shows its *content* theme (سفر),
    // not the requested bedtime theme; only it carries the bookmark.
    expect(find.text('تیار کہانی'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'طوطے کا پیلا سفر, Stored Story · 3 scenes, سفر, آج, محفوظ',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'لومڑی کی رات, AI Story · 3 scenes, رات, ۲ دن پہلے',
      ),
      findsOneWidget,
    );
    expect(find.byType(StoryBookmarkBadge), findsOneWidget);

    // Switching to Zara shows Zara's history only.
    await session.selectChild(zara);
    await _settle(tester);
    expect(find.text('زارا کی کہانی'), findsOneWidget);
    expect(find.text('لومڑی کی رات'), findsNothing);
    expect(find.text('طوطے کا پیلا سفر'), findsNothing);
  });

  testWidgets('a card opens that saved story; back returns through My '
      'Stories and Stories & Poems to Kids Home, with no duplicate entry', (
    tester,
  ) async {
    final history = StoryHistory();
    final session = await _launch(tester, stories: _services(history));
    final childId = session.selectedChild!.id;
    await history.recordCreated(
      _story(
        childId: childId,
        id: 'a',
        title: 'پہلی کہانی',
        scenes: const ['الف منظر'],
        at: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    await history.recordCreated(
      _story(
        childId: childId,
        id: 'b',
        title: 'دوسری کہانی',
        scenes: const ['ب منظر', 'دوسرا'],
        attempts: [_attempt],
      ),
    );

    await _openMyStories(tester);
    await _tap(tester, find.text('پہلی کہانی'));
    final reader = tester.widget<StoryReaderScreen>(
      find.byType(StoryReaderScreen),
    );
    expect(reader.storyId, 'a');
    expect(find.text('الف منظر'), findsOneWidget);
    expect(find.text('1 / 1'), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(find.byType(StoryHistoryScreen), findsOneWidget);
    await _tap(tester, find.text('دوسری کہانی'));
    expect(find.text('ب منظر'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));

    // Reopening created nothing new and lost nothing.
    final stories = history.storiesFor(childId);
    expect([for (final s in stories) s.id], ['b', 'a']);
    expect(history.find(childId, 'b')!.quizAttempts, hasLength(1));

    await _tap(tester, find.bySemanticsLabel('واپس جائیں').first);
    expect(find.byType(StoriesHomeScreen), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('واپس جائیں').first);
    expect(find.byType(KidsHomeScreen), findsOneWidget);
  });

  testWidgets('the bookmark set in the reader shows on the My Stories card', (
    tester,
  ) async {
    final history = StoryHistory();
    final session = await _launch(tester, stories: _services(history));
    final childId = session.selectedChild!.id;
    await history.recordCreated(_story(childId: childId, attempts: [_attempt]));

    await _openMyStories(tester);
    expect(find.byType(StoryBookmarkBadge), findsNothing);
    await _tap(tester, find.text('لومڑی کی رات'));
    await _tap(tester, find.bySemanticsLabel('کہانی محفوظ کریں'));
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(find.byType(StoryBookmarkBadge), findsOneWidget);
    expect(history.find(childId, 'g1')!.bookmarked, isTrue);
    expect(history.find(childId, 'g1')!.quizAttempts, hasLength(1));

    // And off again, from the reader.
    await _tap(tester, find.text('لومڑی کی رات'));
    await _tap(tester, find.bySemanticsLabel('کہانی محفوظ کریں'));
    await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
    expect(find.byType(StoryBookmarkBadge), findsNothing);
  });

  testWidgets('finishing a story reopened from My Stories shows the Story '
      'Completed pop-up, each time', (tester) async {
    final history = StoryHistory();
    final narrators = <_FakeNarrator>[];
    final session = await _launch(
      tester,
      stories: _services(history, narrators: narrators),
    );
    await history.recordCreated(
      _story(
        childId: session.selectedChild!.id,
        source: StorySource.storedFallback,
        scenes: const ['ایک', 'دو'],
      ),
    );
    await _openMyStories(tester);

    for (var visit = 0; visit < 2; visit++) {
      await _tap(tester, find.text('لومڑی کی رات'));
      final narrator = narrators.last;
      expect(narrator.spoken, ['ایک']);
      narrator.finish();
      await _settle(tester);
      expect(find.byType(StoryCompleteDialog), findsNothing);
      narrator.finish();
      await _settle(tester);
      expect(find.byType(StoryCompleteDialog), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('ٹیسٹ شروع کریں'));
      // Phase 5: the quiz opens above the reader; Back returns to it.
      expect(find.byType(StoryQuizScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('واپس جائیں'));
      expect(find.byType(StoryHistoryScreen), findsOneWidget);
    }
    expect(history.storiesFor(session.selectedChild!.id), hasLength(1));
  });

  for (final size in const [Size(360, 640), Size(390, 844), Size(800, 1280)]) {
    testWidgets(
      'My Stories fits at ${size.width.toInt()}x${size.height.toInt()} '
      'with long titles and missing pictures',
      (tester) async {
        final history = StoryHistory();
        final session = await _launch(
          tester,
          logicalSize: size,
          stories: _services(history),
        );
        final childId = session.selectedChild!.id;
        final now = DateTime.now();
        for (var i = 0; i < 5; i++) {
          await history.recordCreated(
            _story(
              childId: childId,
              id: 's$i',
              title: i.isEven
                  ? 'ایک بہت لمبے نام والی کہانی جس کا نام ختم ہی نہیں ہوتا $i'
                  : 'چھوٹی $i',
              source: i == 0 ? StorySource.storedFallback : StorySource.ai,
              bookmarked: i == 0,
              // A picture that does not exist falls back to the placeholder.
              image: i == 1 ? 'assets/images/stories/missing.jpg' : null,
              at: now.subtract(Duration(days: i * 9)),
            ),
          );
        }
        await _openMyStories(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(HistoryStoryCard), findsNWidgets(5));
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -2000),
        );
        await _settle(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
