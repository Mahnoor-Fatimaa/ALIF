import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/stories/generated_story.dart';
import '../../models/stories/story_quiz.dart';

/// Each child's created stories ("My Stories"), kept on this device.
///
/// With [persist] the history survives restarts (SharedPreferences, key
/// `storyHistory_{childId}`, one JSON list per child, so children never
/// share entries); without it the history lives in memory only (tests).
/// It is not synced to the cloud.
class StoryHistory extends ChangeNotifier {
  StoryHistory({SharedPreferences? persist}) : _prefs = persist;

  final SharedPreferences? _prefs;
  final Map<String, List<GeneratedStory>> _byChild = {};

  static String _key(String childId) => 'storyHistory_$childId';

  List<GeneratedStory> _storiesOf(String childId) {
    return _byChild.putIfAbsent(childId, () {
      final raw = _prefs?.getString(_key(childId));
      if (raw == null) return [];
      final stories = <GeneratedStory>[];
      try {
        final list = jsonDecode(raw);
        if (list is List) {
          for (final item in list) {
            try {
              final story = GeneratedStory.fromJson(item);
              // Entries saved under another child are never shown here.
              if (story.childId == childId) stories.add(story);
            } on FormatException catch (e) {
              debugPrint('StoryHistory: skipped a malformed story ($e)');
            }
          }
        }
      } on FormatException {
        // A corrupt entry starts empty rather than crashing the module.
      }
      return stories;
    });
  }

  /// The child's stories, most recently requested first.
  List<GeneratedStory> storiesFor(String childId) =>
      [..._storiesOf(childId)]
        ..sort((a, b) => b.lastRequestedAt.compareTo(a.lastRequestedAt));

  GeneratedStory? find(String childId, String storyId) =>
      _storiesOf(childId).where((s) => s.id == storyId).firstOrNull;

  /// Adds a newly created story and returns the entry that was saved.
  ///
  /// A stored fallback story the child already has is not duplicated: the
  /// existing entry keeps its id, bookmark and quiz attempts, and takes
  /// the new request, reason and date.
  Future<GeneratedStory> recordCreated(GeneratedStory story) async {
    final stories = _storiesOf(story.childId);
    var saved = story;
    final index = story.storedStoryId == null
        ? -1
        : stories.indexWhere(
            (s) =>
                s.source == StorySource.storedFallback &&
                s.storedStoryId == story.storedStoryId,
          );
    if (index >= 0) {
      saved = stories[index].copyWith(
        title: story.title,
        scenes: story.scenes,
        requested: story.requested,
        contentOptions: story.contentOptions,
        fallbackReason: story.fallbackReason,
        lastRequestedAt: story.lastRequestedAt,
      );
      stories[index] = saved;
    } else {
      stories.add(saved);
    }
    notifyListeners();
    await _save(story.childId);
    return saved;
  }

  Future<void> setBookmarked(String childId, String storyId, bool value) =>
      _update(childId, storyId, (s) => s.copyWith(bookmarked: value));

  /// Appends one completed quiz attempt to the child's story, keeping all
  /// earlier attempts. Returns true only when it was stored (and, with
  /// [persist], written to the device).
  ///
  /// Each call appends one entry; the quiz screen calls it once per
  /// completed attempt (`StoryQuizController.finish` returns an attempt
  /// only once). If the write fails, only the entry added here is taken
  /// out again: anything else changed while
  /// the write was pending (a bookmark, another attempt) is kept, and the
  /// list is written once more so the device does not keep an attempt
  /// that was reported as not saved.
  Future<bool> addQuizAttempt(
    String childId,
    String storyId,
    QuizAttempt attempt,
  ) async {
    final stories = _storiesOf(childId);
    final index = stories.indexWhere((s) => s.id == storyId);
    if (index < 0) return false;
    final story = stories[index];
    stories[index] = story.copyWith(
      quizAttempts: [...story.quizAttempts, attempt],
    );
    if (await _trySave(childId)) {
      notifyListeners();
      return true;
    }
    final now = stories.indexWhere((s) => s.id == storyId);
    if (now >= 0) {
      final attempts = [...stories[now].quizAttempts];
      final added = attempts.lastIndexWhere((a) => identical(a, attempt));
      if (added >= 0) attempts.removeAt(added);
      stories[now] = stories[now].copyWith(quizAttempts: attempts);
    }
    await _trySave(childId);
    return false;
  }

  Future<void> _update(
    String childId,
    String storyId,
    GeneratedStory Function(GeneratedStory) change,
  ) async {
    final stories = _storiesOf(childId);
    final index = stories.indexWhere((s) => s.id == storyId);
    if (index < 0) return;
    stories[index] = change(stories[index]);
    notifyListeners();
    await _save(childId);
  }

  Future<bool> _trySave(String childId) async {
    try {
      return await _save(childId);
    } catch (e) {
      debugPrint('StoryHistory: not saved ($e)');
      return false;
    }
  }

  /// Writes the child's list; true when written (or kept in memory only).
  Future<bool> _save(String childId) async {
    final prefs = _prefs;
    if (prefs == null) return true;
    return prefs.setString(
      _key(childId),
      jsonEncode([for (final s in _storiesOf(childId)) s.toJson()]),
    );
  }
}
