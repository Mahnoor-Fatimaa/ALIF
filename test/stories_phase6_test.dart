// Module 6 (Stories & Poems), Phase 6: regression tests for the final
// frontend corrections.
//
// C1: the disabled quiz Next button is a solid pale block, not see-through
//     yellow over green, and is still announced as disabled.
// C2: on small phones a right answer scrolls Next into view.
// C3: sending the app to the background stops the question being read.
// C4: the stored story's two corrected wrong-answer options.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alif/app.dart';
import 'package:alif/core/routes/app_routes.dart';
import 'package:alif/core/theme/alif_colors.dart';
import 'package:alif/models/stories/generated_story.dart';
import 'package:alif/models/stories/story_options.dart';
import 'package:alif/models/stories/story_quiz.dart';
import 'package:alif/models/stories/story_video.dart';
import 'package:alif/screens/home/kids_home_screen.dart';
import 'package:alif/screens/stories/story_quiz_screen.dart';
import 'package:alif/screens/stories/widgets/stories_parts.dart';
import 'package:alif/services/app_prefs.dart';
import 'package:alif/services/audio_service.dart';
import 'package:alif/services/demo/demo_backend.dart';
import 'package:alif/services/stories/narrator.dart';
import 'package:alif/services/stories/stories_scope.dart';
import 'package:alif/services/stories/story_history.dart';
import 'package:alif/services/stories/story_library.dart';
import 'package:alif/services/stories/story_quiz_source.dart';
import 'package:alif/state/session_controller.dart';
import 'package:alif/widgets/toy_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Test data and fakes ─────────────────────────────────────────────────

// The stored story's first question, as the quiz shows it.
const _questions = [
  QuizQuestion(
    prompt: 'طوطا کس رنگ کے باغ میں گیا؟',
    options: ['پیلے باغ میں', 'نیلے سمندر میں', 'لال پہاڑ پر', 'کالے جنگل میں'],
    correctIndex: 0,
  ),
  QuizQuestion(
    prompt: 'باغ میں طوطے کو کون ملا؟',
    options: ['ہاتھی', 'خرگوش', 'شیر', 'بندر'],
    correctIndex: 1,
  ),
  QuizQuestion(
    prompt: 'خرگوش کیا ڈھونڈ رہا تھا؟',
    options: ['میٹھے سیب', 'پیلے پھول', 'نیلی گیند', 'ہرا پتا'],
    correctIndex: 0,
  ),
];

GeneratedStory _story(String childId) {
  final when = DateTime(2026, 12, 11, 9);
  return GeneratedStory(
    id: 'g1',
    childId: childId,
    title: 'طوطے کا پیلا سفر',
    scenes: const [
      StoryScene(text: 'ایک'),
      StoryScene(text: 'دو'),
    ],
    source: StorySource.storedFallback,
    requested: StoryOptions.defaults,
    contentOptions: StoryOptions.defaults,
    storedStoryId: 'stored-parrot-yellow-journey',
    fallbackReason: FallbackReason.backendUnavailable,
    createdAt: when,
    lastRequestedAt: when,
  );
}

class _EmptyLibrary implements StoryLibrary {
  @override
  Future<List<StoryVideo>> loadAll() async => const [];
}

class _QuizSource implements StoryQuizSource {
  @override
  Future<List<QuizQuestion>> questionsFor(GeneratedStory story) async =>
      _questions;

  @override
  QuizQuestionSource sourceFor(GeneratedStory story) =>
      QuizQuestionSource.stored;
}

/// A narrator whose utterances only end when stopped.
class _FakeNarrator implements Narrator {
  Completer<NarrationEnd>? _current;
  int stops = 0;

  bool get speaking => _current != null;

  @override
  Future<bool> prepare() async => true;

  @override
  Future<NarrationEnd> speak(
    String text, {
    void Function(double fraction)? onProgress,
  }) => (_current = Completer<NarrationEnd>()).future;

  @override
  Future<void> stop() async {
    stops++;
    final c = _current;
    _current = null;
    if (c != null && !c.isCompleted) c.complete(NarrationEnd.stopped);
  }

  @override
  Future<void> dispose() => stop();
}

// ── App helpers ─────────────────────────────────────────────────────────

/// Signs in, picks the first child at a normal phone size, then switches
/// to [size] and opens the quiz for the child's story.
Future<void> _openQuiz(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  List<_FakeNarrator>? narrators,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844) * 3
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
  final history = StoryHistory();
  await tester.pumpWidget(
    AlifApp(
      session: session,
      audio: AudioService.silent()..setSoundOn(true),
      stories: StoriesServices.ephemeral(
        library: _EmptyLibrary(),
        history: history,
        quizSource: _QuizSource(),
        newNarrator: () {
          final n = _FakeNarrator();
          narrators?.add(n);
          return n;
        },
      ),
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

  await history.recordCreated(_story(session.selectedChild!.id));
  tester.view.physicalSize = size * 3;
  await _settle(tester);
  Navigator.of(
    tester.element(find.byType(KidsHomeScreen)),
  ).pushNamed(AppRoutes.storyQuiz, arguments: 'g1');
  await _settle(tester);
  expect(find.byType(StoryQuizScreen), findsOneWidget);
  expect(find.text(_questions[0].prompt), findsOneWidget);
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

Finder _next() => find.byWidgetPredicate(
  (w) => w is StoriesBlockButton && w.label == 'اگلا سوال',
);

Color _fillOf(WidgetTester tester, Finder button) => tester
    .widget<ToyBlockSurface>(
      find.descendant(of: button, matching: find.byType(ToyBlockSurface)),
    )
    .color;

void main() {
  group('C1 disabled button', () {
    Future<void> pumpButton(WidgetTester tester, VoidCallback? onPressed) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              backgroundColor: AlifColors.primary,
              body: Center(
                child: StoriesBlockButton(
                  icon: Symbols.arrow_back,
                  label: 'اگلا سوال',
                  urdu: true,
                  style: StoriesButtonStyle.yellow,
                  onPressed: onPressed,
                ),
              ),
            ),
          ),
        );

    testWidgets('disabled is a solid pale block, announced disabled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpButton(tester, null);
      final button = find.byType(StoriesBlockButton);
      expect(_fillOf(tester, button), AlifColors.surfaceContainerHigh);
      expect(_fillOf(tester, button).a, 1.0);
      expect(
        find.ancestor(of: button, matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('اگلا سوال')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });

    testWidgets('enabled keeps the design yellow', (tester) async {
      var taps = 0;
      await pumpButton(tester, () => taps++);
      final button = find.byType(StoriesBlockButton);
      expect(_fillOf(tester, button), AlifColors.sunnyYellow);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('quiz Next: disabled before and after a wrong pick, '
        'yellow after the right one, with no see-through layer', (
      tester,
    ) async {
      await _openQuiz(tester);
      expect(_fillOf(tester, _next()), AlifColors.surfaceContainerHigh);
      expect(
        find.ancestor(of: _next(), matching: find.byType(Opacity)),
        findsNothing,
      );

      await _tap(tester, find.text(_questions[0].options[1])); // wrong
      expect(find.text('دوبارہ کوشش کریں!'), findsOneWidget);
      expect(_fillOf(tester, _next()), AlifColors.surfaceContainerHigh);

      await _tap(tester, find.text(_questions[0].options[0])); // right
      expect(_fillOf(tester, _next()), AlifColors.sunnyYellow);
    });
  });

  group('C2 Next scrolled into view on small phones', () {
    for (final size in const [Size(320, 568), Size(360, 640)]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}', (
        tester,
      ) async {
        await _openQuiz(tester, size: size);
        // Pick the right answer without scrolling first.
        await tester.tap(find.text(_questions[0].options[0]));
        await _settle(tester);
        expect(find.text('شاباش! بالکل درست جواب'), findsOneWidget);
        final rect = tester.getRect(_next());
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        expect(rect.top, greaterThanOrEqualTo(0));

        // Next works from there, and the new question shows.
        await tester.tap(_next());
        await _settle(tester);
        expect(find.text(_questions[1].prompt), findsOneWidget);
      });
    }

    testWidgets('a wrong pick does not move the page', (tester) async {
      await _openQuiz(tester, size: const Size(320, 568));
      final scroll = find
          .descendant(
            of: find.byType(StoryQuizScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final before = tester.state<ScrollableState>(scroll).position.pixels;
      await tester.tap(find.text(_questions[0].options[1]));
      await _settle(tester);
      expect(tester.state<ScrollableState>(scroll).position.pixels, before);
    });
  });

  group('C3 background stops the question audio', () {
    testWidgets('paused while reading: narrator stopped, status cleared', (
      tester,
    ) async {
      final narrators = <_FakeNarrator>[];
      await _openQuiz(tester, narrators: narrators);
      await _tap(tester, find.bySemanticsLabel('سوال سنیں'));
      expect(narrators, hasLength(1));
      expect(narrators.single.speaking, isTrue);
      expect(find.text('سوال پڑھا جا رہا ہے...'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await _settle(tester);
      expect(narrators.single.speaking, isFalse);
      expect(find.text('سوال پڑھا جا رہا ہے...'), findsNothing);

      // Back in the foreground the quiz carries on as before.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(find.text(_questions[0].prompt), findsOneWidget);
      await _tap(tester, find.text(_questions[0].options[0]));
      expect(_fillOf(tester, _next()), AlifColors.sunnyYellow);
    });

    testWidgets('backgrounding before any audio changes nothing', (
      tester,
    ) async {
      final narrators = <_FakeNarrator>[];
      await _openQuiz(tester, narrators: narrators);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await _settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(narrators, isEmpty); // no narrator was created just for this
      expect(find.text(_questions[0].prompt), findsOneWidget);
    });
  });

  group('C4 stored story wording', () {
    test('the two corrected wrong answers; right answers unchanged', () {
      final json =
          jsonDecode(
                File('assets/stories/stored_stories.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final story = (json['stories'] as List).first as Map<String, dynamic>;
      final questions = [
        for (final q in story['questions'] as List)
          QuizQuestion.fromJson(q as Map<String, dynamic>),
      ];
      expect(questions, hasLength(3));
      final q3 = questions[2];
      expect(q3.options, ['میٹھے سیب', 'پیلے پھول', 'نیلی گیند', 'ہرا پتا']);
      expect(q3.options[q3.correctIndex], 'میٹھے سیب');
      expect(questions[0].options[questions[0].correctIndex], 'پیلے باغ میں');
      expect(questions[1].options[questions[1].correctIndex], 'خرگوش');
      final all = [for (final q in questions) ...q.options].join(' ');
      expect(all, isNot(contains('نیلا گیند')));
      expect(all, isNot(contains('ہرا پتہ')));
    });
  });
}
