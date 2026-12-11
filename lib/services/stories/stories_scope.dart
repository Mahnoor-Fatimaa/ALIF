import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'narrator.dart';
import 'story_flags.dart';
import 'story_generator.dart';
import 'story_history.dart';
import 'story_library.dart';
import 'story_quiz_source.dart';
import 'stored_stories.dart';

/// Everything Module 6 (Stories & Poems) needs, created once in `main`.
class StoriesServices {
  StoriesServices({
    required this.library,
    required this.flags,
    required this.history,
    required this.storedStories,
    required this.generation,
    required this.quizSource,
    required this.newNarrator,
  });

  /// The app's real setup: bundled catalogs, the AI backend client
  /// (pending, so the FR28.1 stored fallback is used), on-device Urdu TTS,
  /// and marks and history kept on this device in SharedPreferences.
  factory StoriesServices.local(SharedPreferences prefs) =>
      StoriesServices._with(
        library: AssetStoryLibrary(),
        flags: StoryFlags(persist: prefs),
        history: StoryHistory(persist: prefs),
        newNarrator: TtsNarrator.new,
      );

  /// Nothing is saved between runs and there is no voice. Used when the
  /// app is built without explicit services (widget tests).
  factory StoriesServices.ephemeral({
    StoryLibrary? library,
    StoryGenerator? generator,
    StoredStoryCatalog? storedStories,
    StoryHistory? history,
    Duration timeout = const Duration(seconds: 20),
    Narrator Function()? newNarrator,
    StoryQuizSource? quizSource,
  }) => StoriesServices._with(
    library: library ?? AssetStoryLibrary(),
    flags: StoryFlags(),
    history: history ?? StoryHistory(),
    generator: generator,
    storedStories: storedStories,
    timeout: timeout,
    newNarrator: newNarrator ?? SilentNarrator.new,
    quizSource: quizSource,
  );

  factory StoriesServices._with({
    required StoryLibrary library,
    required StoryFlags flags,
    required StoryHistory history,
    required Narrator Function() newNarrator,
    StoryGenerator? generator,
    StoredStoryCatalog? storedStories,
    Duration timeout = const Duration(seconds: 20),
    StoryQuizSource? quizSource,
  }) {
    final stored = storedStories ?? AssetStoredStoryCatalog();
    return StoriesServices(
      library: library,
      flags: flags,
      history: history,
      storedStories: stored,
      generation: StoryGenerationService(
        generator: generator ?? const BackendStoryGenerator(),
        stored: stored,
        history: history,
        timeout: timeout,
      ),
      quizSource: quizSource ?? DefaultStoryQuizSource(stored: stored),
      newNarrator: newNarrator,
    );
  }

  final StoryLibrary library;
  final StoryFlags flags;

  /// Each child's created stories (My Stories).
  final StoryHistory history;
  final StoredStoryCatalog storedStories;
  final StoryGenerationService generation;

  /// Asked for fresh questions on every quiz attempt (Phase 5).
  final StoryQuizSource quizSource;

  /// A new narrator for each reader screen, disposed when it closes.
  final Narrator Function() newNarrator;
}

/// Makes [StoriesServices] available to the Stories screens.
class StoriesScope extends InheritedWidget {
  const StoriesScope({super.key, required this.services, required super.child});

  final StoriesServices services;

  static StoriesServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoriesScope>();
    assert(scope != null, 'No StoriesScope above this context');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(StoriesScope oldWidget) =>
      services != oldWidget.services;
}
