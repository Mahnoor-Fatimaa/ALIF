import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/stories/generated_story.dart';
import '../../models/stories/story_options.dart';
import '../../models/stories/story_quiz.dart';
import '../../models/stories/story_request.dart';

/// A team-written, pre-validated story with its own questions (SRS FR28.1
/// fallback). Its [options] describe what the story is actually about.
class StoredStory {
  const StoredStory({
    required this.id,
    required this.title,
    required this.options,
    required this.scenes,
    required this.questions,
  });

  final String id;
  final String title;
  final StoryOptions options;
  final List<StoryScene> scenes;
  final List<QuizQuestion> questions;

  factory StoredStory.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('stored story is not an object');
    }
    final id = json['id'];
    final title = json['title'];
    final options = StoryOptions.fromJson(json['options']);
    final scenes = json['scenes'];
    final questions = json['questions'];
    if (id is! String || title is! String || options == null) {
      throw const FormatException(
        'stored story is missing id, title or options',
      );
    }
    if (scenes is! List || scenes.isEmpty) {
      throw FormatException('stored story $id has no scenes');
    }
    return StoredStory(
      id: id,
      title: title,
      options: options,
      scenes: List.unmodifiable(scenes.map(StoryScene.fromJson)),
      questions: List.unmodifiable(
        (questions is List ? questions : const []).map(QuizQuestion.fromJson),
      ),
    );
  }
}

/// The stored stories bundled with the app.
abstract class StoredStoryCatalog {
  /// The stored story to serve for [request] when AI generation fails.
  Future<StoredStory> fallbackFor(StoryRequest request);

  /// The stored story with [id], or null.
  Future<StoredStory?> byId(String id);
}

/// Reads `assets/stories/stored_stories.json`.
class AssetStoredStoryCatalog implements StoredStoryCatalog {
  AssetStoredStoryCatalog({
    AssetBundle? bundle,
    this.path = 'assets/stories/stored_stories.json',
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String path;
  Future<List<StoredStory>>? _stories;

  Future<List<StoredStory>> _all() => _stories ??= _load();

  Future<List<StoredStory>> _load() async {
    try {
      final json = jsonDecode(await _bundle.loadString(path));
      final list = json is Map ? json['stories'] : null;
      if (list is! List || list.isEmpty) {
        throw const FormatException('no stored stories');
      }
      return List.unmodifiable(list.map(StoredStory.fromJson));
    } catch (_) {
      _stories = null; // let a later call try again
      rethrow;
    }
  }

  /// Prefers a story that matches all the child's options, then one with
  /// the same character, then the first story.
  @override
  Future<StoredStory> fallbackFor(StoryRequest request) async {
    final all = await _all();
    return all.where((s) => s.options == request.options).firstOrNull ??
        all
            .where((s) => s.options.character == request.options.character)
            .firstOrNull ??
        all.first;
  }

  @override
  Future<StoredStory?> byId(String id) async =>
      (await _all()).where((s) => s.id == id).firstOrNull;
}
