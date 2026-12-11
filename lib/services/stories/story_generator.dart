import 'dart:async';
import 'dart:math';

import '../../models/stories/generated_story.dart';
import '../../models/stories/story_request.dart';
import 'story_history.dart';
import 'stored_stories.dart';

/// A story as returned by a generator, before it is saved.
class StoryDraft {
  const StoryDraft({required this.title, required this.scenes});

  final String title;
  final List<StoryScene> scenes;
}

/// Thrown when the story backend cannot be used (not connected, offline).
class StoryServiceUnavailable implements Exception {
  const StoryServiceUnavailable(this.message);

  final String message;

  @override
  String toString() => 'StoryServiceUnavailable: $message';
}

/// Creates a personalised story for a request (FR16.3, FR17.1).
abstract class StoryGenerator {
  Future<StoryDraft> generate(StoryRequest request);
}

/// The AI backend client: **pending**. There is no story backend yet
/// (planned: FastAPI + an LLM with vocabulary and safety checks), so every
/// call reports the service as unavailable and the stored fallback is used.
class BackendStoryGenerator implements StoryGenerator {
  const BackendStoryGenerator();

  @override
  Future<StoryDraft> generate(StoryRequest request) async =>
      throw const StoryServiceUnavailable(
        'The AI story backend is not connected yet.',
      );
}

/// Checks a generated story before it is shown.
abstract class StoryContentValidator {
  bool isValid(StoryDraft draft, StoryRequest request);
}

/// Structural checks only: a title and 1–12 scenes of non-empty text.
///
/// Vocabulary and child-safety validation (FR17.1–17.2) belong to the
/// backend and are **pending**.
class StructuralStoryValidator implements StoryContentValidator {
  const StructuralStoryValidator();

  static const maxScenes = 12;
  static const maxSceneLength = 400;

  @override
  bool isValid(StoryDraft draft, StoryRequest request) =>
      draft.title.trim().isNotEmpty &&
      draft.scenes.isNotEmpty &&
      draft.scenes.length <= maxScenes &&
      draft.scenes.every(
        (s) => s.text.trim().isNotEmpty && s.text.length <= maxSceneLength,
      );
}

/// Lets the screen that asked for a story abandon it.
class GenerationCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

/// Thrown by [StoryGenerationService.create] after its token was cancelled.
/// Nothing is saved.
class StoryGenerationCancelled implements Exception {
  const StoryGenerationCancelled();
}

/// Neither a generated nor a stored story could be provided.
class StoryCreationFailed implements Exception {
  const StoryCreationFailed(this.cause);

  final Object cause;

  @override
  String toString() => 'StoryCreationFailed: $cause';
}

/// Creates a story for the active child and saves it in the history.
///
/// Asks the [generator] and waits at most [timeout] (PER-4). When the
/// backend is unavailable, fails, times out or returns an invalid story,
/// the stored fallback story is served instead (FR28.1), marked
/// [StorySource.storedFallback] with the reason. A late answer after a
/// timeout is ignored.
class StoryGenerationService {
  StoryGenerationService({
    required this.generator,
    required this.stored,
    required this.history,
    this.validator = const StructuralStoryValidator(),
    this.timeout = const Duration(seconds: 20),
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  final StoryGenerator generator;
  final StoredStoryCatalog stored;
  final StoryHistory history;
  final StoryContentValidator validator;
  final Duration timeout;
  final DateTime Function() _clock;
  final Random _random;

  Future<GeneratedStory> create(
    StoryRequest request, {
    GenerationCancelToken? cancel,
  }) async {
    StoryDraft? draft;
    FallbackReason? reason;
    try {
      draft = await generator.generate(request).timeout(timeout);
      if (!validator.isValid(draft, request)) {
        draft = null;
        reason = FallbackReason.validationFailed;
      }
    } on TimeoutException {
      reason = FallbackReason.timeout;
    } on StoryServiceUnavailable {
      reason = FallbackReason.backendUnavailable;
    } catch (_) {
      reason = FallbackReason.generationFailed;
    }
    _checkCancelled(cancel);

    final now = _clock();
    final GeneratedStory story;
    if (draft != null) {
      story = GeneratedStory(
        id: _newId(now),
        childId: request.childId,
        title: draft.title,
        scenes: List.unmodifiable(draft.scenes),
        source: StorySource.ai,
        requested: request.options,
        contentOptions: request.options,
        createdAt: now,
        lastRequestedAt: now,
      );
    } else {
      final StoredStory fallback;
      try {
        fallback = await stored.fallbackFor(request);
      } catch (e) {
        throw StoryCreationFailed(e);
      }
      _checkCancelled(cancel);
      story = GeneratedStory(
        id: _newId(now),
        childId: request.childId,
        title: fallback.title,
        scenes: fallback.scenes,
        source: StorySource.storedFallback,
        requested: request.options,
        contentOptions: fallback.options,
        storedStoryId: fallback.id,
        fallbackReason: reason,
        createdAt: now,
        lastRequestedAt: now,
      );
    }
    try {
      return await history.recordCreated(story);
    } catch (e) {
      throw StoryCreationFailed(e);
    }
  }

  void _checkCancelled(GenerationCancelToken? cancel) {
    if (cancel?.isCancelled ?? false) throw const StoryGenerationCancelled();
  }

  String _newId(DateTime now) =>
      's${now.microsecondsSinceEpoch}${_random.nextInt(1 << 32).toRadixString(36)}';
}
