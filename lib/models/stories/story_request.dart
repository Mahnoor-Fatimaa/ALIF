import 'story_options.dart';

/// What the child asked for on Create AI Story, sent to the story
/// generator.
class StoryRequest {
  const StoryRequest({
    required this.childId,
    required this.childName,
    required this.options,
    this.allowedVocabulary = const [],
  });

  /// The active child profile; the story is saved under this child.
  final String childId;
  final String childName;
  final StoryOptions options;

  /// Words the child has learned (FR17.1). Empty until Module 4
  /// (Vocabulary) provides them.
  final List<String> allowedVocabulary;

  /// The request body for the AI backend once it exists.
  Map<String, Object?> toJson() => {
    'childId': childId,
    'childName': childName,
    ...options.toJson(),
    'allowedVocabulary': allowedVocabulary,
  };

  @override
  String toString() => 'StoryRequest($childId, $options)';
}
